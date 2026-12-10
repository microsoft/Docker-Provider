require "minitest/autorun"
require "tmpdir"
require "fileutils"

$LOAD_PATH.unshift(File.expand_path("../../../../source/plugins/ruby", __dir__))
require "kubelet_tls_test_helpers"
require_relative "kubelet-request"

class KubeletRequestTest < Minitest::Test
  include KubeletTlsTestHelpers

  def setup
    @dir = Dir.mktmpdir("kubelet-request-")
    @cluster_ca, @cluster_ca_key = create_ca("cluster-ca")
    @ca_file = write_pem("ca.crt", @cluster_ca)
    @token_file = File.join(@dir, "token")
    File.write(@token_file, "token\n")
  end

  def teardown
    FileUtils.remove_entry(@dir)
  end

  def test_get_sends_token_only_to_a_trusted_kubelet
    cert, key = create_serving_cert(dns: [NODE_NAME])
    pinned = write_pem("kubelet.crt", cert)

    port, server = serve_once(cert, key, body: "{}")
    response = KubeletRequest.get("/pods", host: "127.0.0.1", port: port, verifier: verifier(pinned_files: [pinned]), token_file: @token_file)
    assert_equal "{}", response.body
    assert_equal({ path: "/pods", authorization: "Bearer token" }, received(server))

    port, server = serve_once(cert, key)
    assert_raises(OpenSSL::SSL::SSLError) do
      KubeletRequest.get("/pods", host: "127.0.0.1", port: port, verifier: verifier, token_file: @token_file)
    end
    assert_nil received(server)
  end

  def test_server_name_is_a_name_the_certificate_is_valid_for
    by_name, by_name_key = create_serving_cert(dns: [NODE_NAME])
    by_ip, by_ip_key = create_serving_cert(ips: ["127.0.0.1"], issuer: [@cluster_ca, @cluster_ca_key])
    pinned = write_pem("kubelet.crt", by_name)

    port, = serve_once(by_name, by_name_key)
    assert_equal NODE_NAME, KubeletRequest.server_name([NODE_NAME, "127.0.0.1"], host: "127.0.0.1", port: port, verifier: verifier(pinned_files: [pinned]))
    port, = serve_once(by_ip, by_ip_key)
    assert_equal "127.0.0.1", KubeletRequest.server_name([NODE_NAME, "127.0.0.1"], host: "127.0.0.1", port: port, verifier: verifier)
    port, = serve_once(by_ip, by_ip_key)
    assert_nil KubeletRequest.server_name(["other-node", "10.0.0.1"], host: "127.0.0.1", port: port, verifier: verifier(server_names: ["127.0.0.1"]))

    common_name_only, common_name_only_key = create_serving_cert
    port, = serve_once(common_name_only, common_name_only_key)
    assert_output(nil, /no DNS or IP subject alternative names/) do
      assert_nil KubeletRequest.server_name([NODE_NAME], host: "127.0.0.1", port: port, verifier: verifier(pinned_files: [write_pem("cn.crt", common_name_only)]))
    end
  end

  def test_ca_bundle_contains_cluster_ca_and_node_serving_certificates
    cert, key = create_serving_cert(dns: [NODE_NAME])
    pinned = write_pem("kubelet-server-current.pem", cert, key)
    bundle = File.join(@dir, "bundle.crt")

    assert_equal 2, KubeletRequest.write_ca_bundle(bundle, ca_file: @ca_file, pinned_files: [pinned, File.join(@dir, "missing.crt")])
    assert_equal [@cluster_ca.to_der, cert.to_der], KubeletTlsVerifier.load_certificates([bundle])
    refute_includes File.read(bundle), "PRIVATE KEY"

    missing = File.join(@dir, "missing.crt")
    assert_equal 0, KubeletRequest.write_ca_bundle(File.join(@dir, "empty.crt"), ca_file: missing, pinned_files: [missing])
    refute File.exist?(File.join(@dir, "empty.crt"))
  end

  private

  def verifier(server_names: ["127.0.0.1", NODE_NAME], pinned_files: [])
    KubeletTlsVerifier.new(server_names, ca_file: @ca_file, pinned_files: pinned_files)
  end
end
