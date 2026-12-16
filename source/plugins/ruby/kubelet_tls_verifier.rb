# frozen_string_literal: true

require "openssl"

# Decides whether the certificate presented by the kubelet on its secure port can be trusted
# before any credentials are sent to it. The kubelet is trusted if it presents the node's own
# serving certificate, or a certificate issued by the cluster CA that is valid for the node.
class KubeletTlsVerifier
  CLUSTER_CA_FILE = "/var/run/secrets/kubernetes.io/serviceaccount/ca.crt"

  # Locations, as mounted into the ama-logs container, of the node's kubelet serving certificate.
  LINUX_NODE_SERVING_CERT_FILES = [
    "/etc/kubernetes/host/certs/kubeletserver.crt",
    "/hostfs/etc/kubernetes/certs/kubeletserver.crt",
    "/hostfs/var/lib/kubelet/pki/kubelet.crt",
    "/hostfs/var/lib/kubelet/pki/kubelet-server-current.pem",
    "/hostfs/var/lib/rancher/k3s/agent/serving-kubelet.crt",
    "/hostfs/var/lib/rancher/rke2/agent/serving-kubelet.crt",
  ].freeze

  # On Windows the host's C:\var is mounted at C:\var and C:\k at C:\etc\kubernetes\host.
  WINDOWS_NODE_SERVING_CERT_FILES = [
    "/var/lib/kubelet/pki/kubelet.crt",
    "/var/lib/kubelet/pki/kubelet-server-current.pem",
    "/etc/kubernetes/host/pki/kubelet.crt",
    "/etc/kubernetes/host/pki/kubelet-server-current.pem",
  ].freeze

  def self.node_serving_cert_files
    os_type = ENV["OS_TYPE"].to_s.strip
    if Gem.win_platform? || os_type.casecmp("windows") == 0
      WINDOWS_NODE_SERVING_CERT_FILES
    else
      LINUX_NODE_SERVING_CERT_FILES
    end
  end

  # Where the node's root filesystem is mounted in the Linux container.
  HOST_FILESYSTEM_ROOT = "/hostfs"

  # Maps a host symlink with an absolute target, such as the kubelet's
  # kubelet-server-current.pem, to that target under the host filesystem mount.
  def self.resolve_host_symlink(file, host_root = HOST_FILESYSTEM_ROOT)
    return file unless file.start_with?("#{host_root}/") && File.symlink?(file)
    target = File.readlink(file)
    target.start_with?("/") ? "#{host_root}#{target}" : file
  rescue StandardError
    file
  end

  # Returns the DER encoding of every certificate in the given PEM files, skipping files that
  # cannot be read and blocks that are not certificates, such as private keys.
  def self.load_certificates(files, host_root: HOST_FILESYSTEM_ROOT)
    files.flat_map do |file|
      begin
        File.read(resolve_host_symlink(file, host_root)).scan(/-----BEGIN CERTIFICATE-----.+?-----END CERTIFICATE-----/m).map do |pem|
          OpenSSL::X509::Certificate.new(pem).to_der
        end
      rescue StandardError
        []
      end
    end
  end

  def initialize(server_names, ca_file: CLUSTER_CA_FILE, pinned_files: self.class.node_serving_cert_files)
    @server_names = server_names.compact.map(&:to_s).reject(&:empty?)
    @pinned_certificates = self.class.load_certificates(pinned_files)
    @store = OpenSSL::X509::Store.new
    @store.purpose = OpenSSL::X509::PURPOSE_SSL_SERVER
    @cluster_ca_loaded = false
    begin
      @store.add_file(ca_file)
      @cluster_ca_loaded = true
    rescue StandardError
    end
    @verified = false
  end

  # Options for Net::HTTP.start. The hostname check is done in the verify callback because
  # the node's own certificate may only be valid for the node name, not its IP.
  def ssl_options
    {
      :use_ssl => true,
      :verify_mode => OpenSSL::SSL::VERIFY_PEER,
      :verify_hostname => false,
      :cert_store => @store,
      :verify_callback => method(:verify_callback),
    }
  end

  # True once the certificate presented in the handshake has been accepted.
  def verified?
    @verified
  end

  def verify_callback(_preverify_ok, store_context)
    # Errors above the leaf are decided at the leaf, so that a pinned self-signed
    # certificate or a kubelet certificate with its own self-signed CA can be accepted.
    return true unless store_context.error_depth == 0
    @verified = trusted?(store_context.current_cert, store_context.chain)
  end

  def trusted?(leaf, chain)
    return false if leaf.nil?
    return true if @pinned_certificates.include?(leaf.to_der)
    return false unless @cluster_ca_loaded

    intermediates = (chain || []).reject { |cert| cert.to_der == leaf.to_der }
    return false unless @store.verify(leaf, intermediates)
    @server_names.any? { |name| OpenSSL::SSL.verify_certificate_identity(leaf, name) }
  end
end
