#!/usr/local/bin/ruby
# frozen_string_literal: true

# Makes requests to the kubelet on this node for main.sh and main.ps1. The service account token is only
# sent once the kubelet's serving certificate has been accepted by KubeletTlsVerifier.
#
#   kubelet-request.rb ca-bundle <file>  writes the certificates trusted for the kubelet to <file>
#   kubelet-request.rb server-name       prints the name the kubelet's certificate is valid for
#   kubelet-request.rb status <path>     prints the HTTP status code of a GET of <path>
#   kubelet-request.rb get <path>        prints the body of a successful GET of <path>

$LOAD_PATH.push("/etc/fluent/plugin")
require "net/http"
require "openssl"
require "kubelet_tls_verifier"

module KubeletRequest
  PORT = 10250
  TOKEN_FILE = "/var/run/secrets/kubernetes.io/serviceaccount/token"

  module_function

  # Writes the cluster CA and the node's kubelet serving certificates to file, for clients
  # that verify the kubelet against a CA file. Returns the number of certificates written.
  def write_ca_bundle(file, ca_file: KubeletTlsVerifier::CLUSTER_CA_FILE, pinned_files: KubeletTlsVerifier.node_serving_cert_files)
    certificates = KubeletTlsVerifier.load_certificates([ca_file] + pinned_files).uniq
    return 0 if certificates.empty?
    temp_file = "#{file}.tmp"
    File.write(temp_file, certificates.map { |der| OpenSSL::X509::Certificate.new(der).to_pem }.join)
    File.rename(temp_file, file)
    certificates.size
  end

  # Sends a GET of path to the kubelet and returns the response. Raises without sending a
  # request if the kubelet's certificate is not trusted.
  def get(path, host:, verifier:, port: PORT, token_file: TOKEN_FILE)
    start(host, port, verifier) do |http|
      request = Net::HTTP::Get.new(path)
      request["Authorization"] = "Bearer #{File.read(token_file).strip}"
      http.request(request)
    end
  end

  # Returns the first of names that the kubelet's certificate is valid for, or nil. Clients that
  # check the certificate against a name, such as Telegraf, need a name the certificate has.
  # Go clients ignore the common name, so only subject alternative names are considered.
  def server_name(names, host:, verifier:, port: PORT)
    certificate = start(host, port, verifier, &:peer_cert)
    if certificate.not_after < Time.now
      warn "kubelet-request: the kubelet serving certificate expired at #{certificate.not_after}"
    end
    unless subject_alt_names?(certificate)
      warn "kubelet-request: the kubelet serving certificate has no DNS or IP subject alternative names"
      return nil
    end
    names.compact.find { |name| !name.empty? && OpenSSL::SSL.verify_certificate_identity(certificate, name) }
  end

  def subject_alt_names?(certificate)
    extension = certificate.extensions.find { |e| e.oid == "subjectAltName" }
    !extension.nil? && extension.value.split(/,\s*/).any? { |name| name.start_with?("DNS:", "IP Address:") }
  end

  def start(host, port, verifier)
    Net::HTTP.start(host, port, { :open_timeout => 10, :read_timeout => 60 }.merge(verifier.ssl_options)) do |http|
      raise "the kubelet serving certificate is not trusted" unless verifier.verified?
      yield http
    end
  end

  def main(args, env = ENV)
    command, argument = args
    host = env["NODE_IP"].to_s
    verifier = KubeletTlsVerifier.new([host, env["HOSTNAME"]])
    case command
    when "ca-bundle"
      raise "no certificates found" if write_ca_bundle(argument).zero?
    when "server-name"
      name = server_name([env["HOSTNAME"], host], host: host, verifier: verifier)
      raise "the kubelet serving certificate is not valid for #{env["HOSTNAME"]} or #{host}" if name.nil?
      puts name
    when "status"
      puts get(argument, host: host, verifier: verifier).code
    when "get"
      response = get(argument, host: host, verifier: verifier)
      raise "the kubelet returned #{response.code}" unless response.is_a?(Net::HTTPSuccess)
      $stdout.write(response.body)
    else
      raise "unknown command #{command.inspect}"
    end
    0
  rescue StandardError => e
    warn "kubelet-request: #{[command, argument].compact.join(" ")} failed: #{e}"
    1
  end
end

exit KubeletRequest.main(ARGV) if $PROGRAM_NAME == __FILE__
