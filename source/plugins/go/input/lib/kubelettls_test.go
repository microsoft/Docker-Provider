package lib

import (
	"crypto/ecdsa"
	"crypto/elliptic"
	"crypto/rand"
	"crypto/tls"
	"crypto/x509"
	"crypto/x509/pkix"
	"encoding/pem"
	"math/big"
	"net"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"testing"
	"time"
)

type testCert struct {
	cert *x509.Certificate
	der  []byte
	key  *ecdsa.PrivateKey
}

func newTestCert(t *testing.T, template *x509.Certificate, issuer *testCert) *testCert {
	t.Helper()
	key, err := ecdsa.GenerateKey(elliptic.P256(), rand.Reader)
	if err != nil {
		t.Fatalf("failed to generate key: %v", err)
	}
	parent, signer := template, key
	if issuer != nil {
		parent, signer = issuer.cert, issuer.key
	}
	der, err := x509.CreateCertificate(rand.Reader, template, parent, &key.PublicKey, signer)
	if err != nil {
		t.Fatalf("failed to create certificate: %v", err)
	}
	cert, err := x509.ParseCertificate(der)
	if err != nil {
		t.Fatalf("failed to parse certificate: %v", err)
	}
	return &testCert{cert: cert, der: der, key: key}
}

func newTestCA(t *testing.T, name string) *testCert {
	return newTestCert(t, &x509.Certificate{
		SerialNumber:          big.NewInt(1),
		Subject:               pkix.Name{CommonName: name},
		NotBefore:             time.Now().Add(-time.Hour),
		NotAfter:              time.Now().Add(time.Hour),
		IsCA:                  true,
		BasicConstraintsValid: true,
		KeyUsage:              x509.KeyUsageCertSign,
	}, nil)
}

func newTestServingCert(t *testing.T, dnsNames []string, ips []net.IP, notAfter time.Time, issuer *testCert) *testCert {
	return newTestCert(t, &x509.Certificate{
		SerialNumber: big.NewInt(2),
		Subject:      pkix.Name{CommonName: "aks-nodepool1-12345678-vmss000000"},
		DNSNames:     dnsNames,
		IPAddresses:  ips,
		NotBefore:    time.Now().Add(-2 * time.Hour),
		NotAfter:     notAfter,
		KeyUsage:     x509.KeyUsageDigitalSignature | x509.KeyUsageKeyEncipherment,
		ExtKeyUsage:  []x509.ExtKeyUsage{x509.ExtKeyUsageServerAuth},
	}, issuer)
}

func certPool(certs ...*testCert) *x509.CertPool {
	pool := x509.NewCertPool()
	for _, c := range certs {
		pool.AddCert(c.cert)
	}
	return pool
}

func writePEM(t *testing.T, path string, blocks ...*pem.Block) {
	t.Helper()
	var data []byte
	for _, b := range blocks {
		data = append(data, pem.EncodeToMemory(b)...)
	}
	if err := os.WriteFile(path, data, 0600); err != nil {
		t.Fatalf("failed to write %s: %v", path, err)
	}
}

func TestVerifyKubeletServingCert(t *testing.T) {
	nodeName := "aks-nodepool1-12345678-vmss000000"
	nodeIP := "10.224.0.4"
	serverNames := []string{nodeIP, nodeName}

	clusterCA := newTestCA(t, "ca")
	otherCA := newTestCA(t, "other-ca")
	signedWithIP := newTestServingCert(t, []string{nodeName}, []net.IP{net.ParseIP(nodeIP)}, time.Now().Add(time.Hour), clusterCA)
	signedWithName := newTestServingCert(t, []string{nodeName}, nil, time.Now().Add(time.Hour), clusterCA)
	signedOtherNode := newTestServingCert(t, []string{"other-node"}, []net.IP{net.ParseIP("10.224.0.5")}, time.Now().Add(time.Hour), clusterCA)
	signedByOtherCA := newTestServingCert(t, []string{nodeName}, []net.IP{net.ParseIP(nodeIP)}, time.Now().Add(time.Hour), otherCA)
	selfSigned := newTestServingCert(t, []string{nodeName}, nil, time.Now().Add(time.Hour), nil)
	expiredSelfSigned := newTestServingCert(t, []string{nodeName}, nil, time.Now().Add(-time.Hour), nil)

	tests := []struct {
		name     string
		rawCerts [][]byte
		roots    *x509.CertPool
		pinned   [][]byte
		wantErr  bool
	}{
		{"no certificate", nil, certPool(clusterCA), nil, true},
		{"cluster CA signed, node IP", [][]byte{signedWithIP.der}, certPool(clusterCA), nil, false},
		{"cluster CA signed, node name", [][]byte{signedWithName.der}, certPool(clusterCA), nil, false},
		{"cluster CA signed, other node", [][]byte{signedOtherNode.der}, certPool(clusterCA), nil, true},
		{"signed by untrusted CA", [][]byte{signedByOtherCA.der, otherCA.der}, certPool(clusterCA), nil, true},
		{"cluster CA unavailable", [][]byte{signedWithIP.der}, nil, nil, true},
		{"self-signed, not pinned", [][]byte{selfSigned.der}, certPool(clusterCA), nil, true},
		{"self-signed, other cert pinned", [][]byte{selfSigned.der}, certPool(clusterCA), [][]byte{expiredSelfSigned.der}, true},
		{"self-signed, pinned", [][]byte{selfSigned.der}, nil, [][]byte{selfSigned.der}, false},
		{"expired, pinned", [][]byte{expiredSelfSigned.der}, nil, [][]byte{expiredSelfSigned.der}, false},
		{"pinned cert sent as intermediate only", [][]byte{signedByOtherCA.der, selfSigned.der}, certPool(clusterCA), [][]byte{selfSigned.der}, true},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			err := verifyKubeletServingCert(tt.rawCerts, serverNames, tt.roots, tt.pinned)
			if (err != nil) != tt.wantErr {
				t.Fatalf("verifyKubeletServingCert() error = %v, wantErr %v", err, tt.wantErr)
			}
		})
	}
}

func TestLoadPEMCertificatesSkipsKeysAndMissingFiles(t *testing.T) {
	dir := t.TempDir()
	leaf := newTestServingCert(t, []string{"node"}, nil, time.Now().Add(time.Hour), nil)
	ca := newTestCA(t, "ca")
	keyDER, err := x509.MarshalECPrivateKey(leaf.key)
	if err != nil {
		t.Fatalf("failed to marshal key: %v", err)
	}
	combined := filepath.Join(dir, "kubelet-server-current.pem")
	writePEM(t, combined,
		&pem.Block{Type: "CERTIFICATE", Bytes: leaf.der},
		&pem.Block{Type: "CERTIFICATE", Bytes: ca.der},
		&pem.Block{Type: "EC PRIVATE KEY", Bytes: keyDER})

	certs := loadPEMCertificates([]string{filepath.Join(dir, "missing.crt"), combined})
	if len(certs) != 2 {
		t.Fatalf("expected 2 certificates, got %d", len(certs))
	}
	if string(certs[0]) != string(leaf.der) || string(certs[1]) != string(ca.der) {
		t.Fatalf("unexpected certificates loaded")
	}
}

func TestLoadPEMCertificatesFollowsAbsoluteHostSymlink(t *testing.T) {
	hostRoot := t.TempDir()
	original := hostFilesystemRoot
	hostFilesystemRoot = hostRoot
	defer func() { hostFilesystemRoot = original }()

	pkiDir := filepath.Join(hostRoot, "var", "lib", "kubelet", "pki")
	if err := os.MkdirAll(pkiDir, 0700); err != nil {
		t.Fatalf("failed to create %s: %v", pkiDir, err)
	}
	leaf := newTestServingCert(t, []string{"node"}, nil, time.Now().Add(time.Hour), nil)
	writePEM(t, filepath.Join(pkiDir, "kubelet-server-2024-01-01-00-00-00.pem"), &pem.Block{Type: "CERTIFICATE", Bytes: leaf.der})
	// The kubelet links the current certificate with an absolute path on the host.
	current := filepath.Join(pkiDir, "kubelet-server-current.pem")
	if err := os.Symlink("/var/lib/kubelet/pki/kubelet-server-2024-01-01-00-00-00.pem", current); err != nil {
		t.Skipf("symlinks are not supported: %v", err)
	}

	certs := loadPEMCertificates([]string{current})
	if len(certs) != 1 || string(certs[0]) != string(leaf.der) {
		t.Fatalf("expected the host symlink target to be loaded, got %d certificates", len(certs))
	}
}

func TestKubeletTLSConfigHandshake(t *testing.T) {
	dir := t.TempDir()
	clusterCA := newTestCA(t, "ca")
	clusterCAPath := filepath.Join(dir, "ca.crt")
	writePEM(t, clusterCAPath, &pem.Block{Type: "CERTIFICATE", Bytes: clusterCA.der})

	signed := newTestServingCert(t, []string{"node"}, []net.IP{net.ParseIP("127.0.0.1")}, time.Now().Add(time.Hour), clusterCA)
	selfSigned := newTestServingCert(t, []string{"node"}, nil, time.Now().Add(time.Hour), nil)
	pinnedPath := filepath.Join(dir, "kubelet.crt")
	writePEM(t, pinnedPath, &pem.Block{Type: "CERTIFICATE", Bytes: selfSigned.der})

	tests := []struct {
		name        string
		server      *testCert
		serverNames []string
		pinnedPaths []string
		wantErr     bool
	}{
		{"cluster CA signed", signed, []string{"127.0.0.1"}, nil, false},
		{"cluster CA signed, wrong name", signed, []string{"10.0.0.1", "other-node"}, nil, true},
		{"self-signed, pinned", selfSigned, []string{"127.0.0.1"}, []string{pinnedPath}, false},
		{"self-signed, not pinned", selfSigned, []string{"127.0.0.1", "node"}, nil, true},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			var gotAuth string
			server := httptest.NewUnstartedServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				gotAuth = r.Header.Get("Authorization")
			}))
			server.TLS = &tls.Config{Certificates: []tls.Certificate{{Certificate: [][]byte{tt.server.der}, PrivateKey: tt.server.key}}}
			server.StartTLS()
			defer server.Close()

			client := &http.Client{Transport: &http.Transport{TLSClientConfig: newKubeletTLSConfig(clusterCAPath, tt.pinnedPaths, tt.serverNames)}}
			req, _ := http.NewRequest("GET", server.URL, nil)
			req.Header.Add("Authorization", "Bearer secret")
			resp, err := client.Do(req)
			if resp != nil {
				resp.Body.Close()
			}
			if (err != nil) != tt.wantErr {
				t.Fatalf("request error = %v, wantErr %v", err, tt.wantErr)
			}
			if tt.wantErr && gotAuth != "" {
				t.Fatalf("credentials were sent to an untrusted kubelet")
			}
		})
	}
}
