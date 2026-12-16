require "openssl"
require "socket"

# Certificates and a one-shot HTTPS server shared by the kubelet TLS tests.
module KubeletTlsTestHelpers
  NODE_NAME = "aks-nodepool1-12345678-vmss000000"
  NODE_IP = "10.224.0.4"

  # Accepts one HTTPS connection presenting the given certificate and answers a request on it.
  # Returns the port and a thread whose value is the path and Authorization header of the
  # request received, or nil if the client did not send a request.
  def serve_once(cert, key, status: 200, body: "")
    tcp_server = TCPServer.new("127.0.0.1", 0)
    port = tcp_server.addr[1]
    context = OpenSSL::SSL::SSLContext.new
    context.cert = cert
    context.key = key
    ssl_server = OpenSSL::SSL::SSLServer.new(tcp_server, context)
    thread = Thread.new do
      begin
        socket = ssl_server.accept
        request_line = socket.gets
        headers = []
        while (line = socket.gets) && line != "\r\n"
          headers << line
        end
        if request_line
          socket.write("HTTP/1.1 #{status} Status\r\nContent-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}")
        end
        socket.close
        auth = headers.find { |h| h.downcase.start_with?("authorization:") }
        request_line && { path: request_line.split[1], authorization: auth && auth.split(":", 2)[1].strip }
      rescue StandardError
        nil
      ensure
        tcp_server.close
      end
    end
    [port, thread]
  end

  def received(server)
    server.join(5) && server.value
  end

  def create_ca(name)
    key = OpenSSL::PKey::EC.generate("prime256v1")
    cert = new_cert(name, key, Time.now + 3600)
    ef = OpenSSL::X509::ExtensionFactory.new(cert, cert)
    cert.add_extension(ef.create_extension("basicConstraints", "CA:TRUE", true))
    cert.add_extension(ef.create_extension("keyUsage", "keyCertSign,cRLSign", true))
    cert.sign(key, OpenSSL::Digest.new("SHA256"))
    [cert, key]
  end

  def create_serving_cert(dns: [], ips: [], issuer: nil, not_after: Time.now + 3600)
    key = OpenSSL::PKey::EC.generate("prime256v1")
    cert = new_cert(NODE_NAME, key, not_after)
    issuer_cert, issuer_key = issuer || [cert, key]
    cert.issuer = issuer_cert.subject
    ef = OpenSSL::X509::ExtensionFactory.new(issuer_cert, cert)
    cert.add_extension(ef.create_extension("extendedKeyUsage", "serverAuth"))
    sans = dns.map { |d| "DNS:#{d}" } + ips.map { |ip| "IP:#{ip}" }
    cert.add_extension(ef.create_extension("subjectAltName", sans.join(","))) unless sans.empty?
    cert.sign(issuer_key, OpenSSL::Digest.new("SHA256"))
    [cert, key]
  end

  def new_cert(name, key, not_after)
    cert = OpenSSL::X509::Certificate.new
    cert.version = 2
    cert.serial = OpenSSL::BN.rand(64)
    cert.subject = OpenSSL::X509::Name.new([["CN", name]])
    cert.issuer = cert.subject
    cert.public_key = key
    cert.not_before = Time.now - 7200
    cert.not_after = not_after
    cert
  end

  def write_pem(name, *objects)
    path = File.join(@dir, name)
    File.write(path, objects.map(&:to_pem).join)
    path
  end
end
