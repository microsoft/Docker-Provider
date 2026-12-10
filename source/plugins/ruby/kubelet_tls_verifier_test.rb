require "minitest/autorun"
require "net/http"
require "openssl"
require "tmpdir"
require "fileutils"
require_relative "kubelet_tls_verifier"
require_relative "kubelet_tls_test_helpers"

class KubeletTlsVerifierTest < Minitest::Test
  include KubeletTlsTestHelpers

  def setup
    @dir = Dir.mktmpdir("kubelet-tls-")
    @cluster_ca, @cluster_ca_key = create_ca("cluster-ca")
    @ca_file = write_pem("ca.crt", @cluster_ca)
  end

  def teardown
    FileUtils.remove_entry(@dir)
  end

  def test_cluster_ca_signed_certificate_valid_for_node
    by_ip, = create_serving_cert(ips: [NODE_IP], issuer: [@cluster_ca, @cluster_ca_key])
    by_name, = create_serving_cert(dns: [NODE_NAME], issuer: [@cluster_ca, @cluster_ca_key])

    assert verifier.trusted?(by_ip, [by_ip, @cluster_ca])
    assert verifier.trusted?(by_name, [by_name])
  end

  def test_cluster_ca_signed_certificate_for_another_node_is_rejected
    other, = create_serving_cert(dns: ["other-node"], ips: ["10.224.0.5"], issuer: [@cluster_ca, @cluster_ca_key])

    refute verifier.trusted?(other, [other, @cluster_ca])
  end

  def test_certificate_from_untrusted_ca_is_rejected
    other_ca, other_ca_key = create_ca("other-ca")
    cert, = create_serving_cert(dns: [NODE_NAME], ips: [NODE_IP], issuer: [other_ca, other_ca_key])

    refute verifier.trusted?(cert, [cert, other_ca])
  end

  def test_self_signed_certificate_is_trusted_only_when_pinned
    cert, key = create_serving_cert(dns: [NODE_NAME])
    expired, = create_serving_cert(dns: [NODE_NAME], not_after: Time.now - 3600)
    pinned = write_pem("kubelet-server-current.pem", cert, key, expired)

    refute verifier.trusted?(cert, [cert])
    assert verifier(pinned_files: [pinned]).trusted?(cert, [cert])
    assert verifier(pinned_files: [pinned]).trusted?(expired, [expired])
  end

  def test_only_pinned_certificates_are_trusted_without_cluster_ca
    signed, = create_serving_cert(ips: [NODE_IP], issuer: [@cluster_ca, @cluster_ca_key])
    self_signed, = create_serving_cert(dns: [NODE_NAME])
    pinned = write_pem("kubelet.crt", self_signed)
    missing_ca = verifier(ca_file: File.join(@dir, "missing.crt"), pinned_files: [pinned])

    refute missing_ca.trusted?(signed, [signed, @cluster_ca])
    assert missing_ca.trusted?(self_signed, [self_signed])
  end

  def test_load_certificates_skips_keys_and_missing_files
    cert, key = create_serving_cert(dns: [NODE_NAME])
    file = write_pem("kubelet-server-current.pem", cert, key, @cluster_ca)

    certs = KubeletTlsVerifier.load_certificates([File.join(@dir, "missing.crt"), file])

    assert_equal [cert.to_der, @cluster_ca.to_der], certs
  end

  def test_load_certificates_follows_absolute_host_symlink
    cert, = create_serving_cert(dns: [NODE_NAME])
    pki_dir = File.join(@dir, "var", "lib", "kubelet", "pki")
    FileUtils.mkdir_p(pki_dir)
    File.write(File.join(pki_dir, "kubelet-server-2024-01-01-00-00-00.pem"), cert.to_pem)
    # The kubelet links the current certificate with an absolute path on the host.
    current = File.join(pki_dir, "kubelet-server-current.pem")
    File.symlink("/var/lib/kubelet/pki/kubelet-server-2024-01-01-00-00-00.pem", current)

    assert_equal [cert.to_der], KubeletTlsVerifier.load_certificates([current], host_root: @dir)
  end

  def test_credentials_are_sent_only_to_a_trusted_kubelet
    signed, signed_key = create_serving_cert(ips: ["127.0.0.1"], issuer: [@cluster_ca, @cluster_ca_key])
    self_signed, self_signed_key = create_serving_cert(dns: [NODE_NAME])
    pinned = write_pem("kubelet.crt", self_signed)

    assert_equal "Bearer token", request(signed, signed_key, verifier(server_names: ["127.0.0.1"]))
    assert_equal "Bearer token", request(self_signed, self_signed_key, verifier(server_names: ["127.0.0.1"], pinned_files: [pinned]))
    assert_nil request(signed, signed_key, verifier(server_names: ["10.0.0.1", "other-node"]))
    assert_nil request(self_signed, self_signed_key, verifier(server_names: ["127.0.0.1", NODE_NAME]))
  end

  private

  def verifier(server_names: [NODE_IP, NODE_NAME], ca_file: @ca_file, pinned_files: [])
    KubeletTlsVerifier.new(server_names, ca_file: ca_file, pinned_files: pinned_files)
  end

  # Returns the Authorization header received by a kubelet presenting the given certificate,
  # or nil if the client did not send a request.
  def request(cert, key, verifier)
    port, server = serve_once(cert, key)
    begin
      Net::HTTP.start("127.0.0.1", port, nil, { :open_timeout => 5, :read_timeout => 5 }.merge(verifier.ssl_options)) do |http|
        raise "not verified" unless verifier.verified?
        req = Net::HTTP::Get.new("/pods")
        req["Authorization"] = "Bearer token"
        http.request(req)
      end
    rescue StandardError
    end
    received(server)&.fetch(:authorization)
  end
end
