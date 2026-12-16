package lib

import (
	"bytes"
	"crypto/tls"
	"crypto/x509"
	"encoding/pem"
	"errors"
	"fmt"
	"os"
	"runtime"
	"strings"
)

// Locations, as mounted into the ama-logs containers, where the node's own kubelet
// serving certificate can be found. A kubelet presenting exactly one of these
// certificates is trusted even when it is self-signed.
var linuxKubeletServingCertPaths = []string{
	"/etc/kubernetes/host/certs/kubeletserver.crt",
	"/hostfs/etc/kubernetes/certs/kubeletserver.crt",
	"/hostfs/var/lib/kubelet/pki/kubelet.crt",
	"/hostfs/var/lib/kubelet/pki/kubelet-server-current.pem",
	"/hostfs/var/lib/rancher/k3s/agent/serving-kubelet.crt",
	"/hostfs/var/lib/rancher/rke2/agent/serving-kubelet.crt",
}

// On Windows the host's C:\var is mounted at C:\var and C:\k at C:\etc\kubernetes\host.
var windowsKubeletServingCertPaths = []string{
	"/var/lib/kubelet/pki/kubelet.crt",
	"/var/lib/kubelet/pki/kubelet-server-current.pem",
	"/etc/kubernetes/host/pki/kubelet.crt",
	"/etc/kubernetes/host/pki/kubelet-server-current.pem",
}

func kubeletServingCertPaths() []string {
	if runtime.GOOS == "windows" || strings.EqualFold(os.Getenv("OS_TYPE"), "windows") {
		return windowsKubeletServingCertPaths
	}
	return linuxKubeletServingCertPaths
}

// newKubeletTLSConfig returns a TLS config that only accepts the kubelet if it presents
// either the node's own serving certificate or a certificate issued by the cluster CA
// that is valid for one of serverNames.
func newKubeletTLSConfig(clusterCAPath string, pinnedCertPaths []string, serverNames []string) *tls.Config {
	return &tls.Config{
		// Chain and name checks are done in VerifyPeerCertificate so that a
		// self-signed kubelet certificate found on the node can also be trusted.
		InsecureSkipVerify: true,
		VerifyPeerCertificate: func(rawCerts [][]byte, _ [][]*x509.Certificate) error {
			var roots *x509.CertPool
			if caPEM, err := os.ReadFile(clusterCAPath); err == nil {
				pool := x509.NewCertPool()
				if pool.AppendCertsFromPEM(caPEM) {
					roots = pool
				}
			}
			return verifyKubeletServingCert(rawCerts, serverNames, roots, loadPEMCertificates(pinnedCertPaths))
		},
	}
}

func verifyKubeletServingCert(rawCerts [][]byte, serverNames []string, roots *x509.CertPool, pinnedCerts [][]byte) error {
	if len(rawCerts) == 0 {
		return errors.New("kubelet did not present a certificate")
	}

	for _, pinned := range pinnedCerts {
		if bytes.Equal(rawCerts[0], pinned) {
			return nil
		}
	}

	if roots == nil {
		return errors.New("kubelet certificate does not match the node's certificate and the cluster CA is unavailable")
	}

	leaf, err := x509.ParseCertificate(rawCerts[0])
	if err != nil {
		return fmt.Errorf("failed to parse kubelet certificate: %w", err)
	}
	intermediates := x509.NewCertPool()
	for _, raw := range rawCerts[1:] {
		if cert, err := x509.ParseCertificate(raw); err == nil {
			intermediates.AddCert(cert)
		}
	}
	if _, err := leaf.Verify(x509.VerifyOptions{Roots: roots, Intermediates: intermediates}); err != nil {
		return fmt.Errorf("kubelet certificate is not trusted: %w", err)
	}

	for _, name := range serverNames {
		if name != "" && leaf.VerifyHostname(name) == nil {
			return nil
		}
	}
	return fmt.Errorf("kubelet certificate is not valid for %v", serverNames)
}

// hostFilesystemRoot is where the node's root filesystem is mounted in the Linux container.
var hostFilesystemRoot = "/hostfs"

// resolveHostSymlink maps a host symlink with an absolute target, such as the kubelet's
// kubelet-server-current.pem, to that target under the host filesystem mount.
func resolveHostSymlink(path string) string {
	if !strings.HasPrefix(path, hostFilesystemRoot+"/") {
		return path
	}
	target, err := os.Readlink(path)
	if err != nil || !strings.HasPrefix(target, "/") {
		return path
	}
	return hostFilesystemRoot + target
}

// loadPEMCertificates returns the DER bytes of every CERTIFICATE block in the given
// files, skipping files that cannot be read and non-certificate blocks such as keys.
func loadPEMCertificates(paths []string) [][]byte {
	var certs [][]byte
	for _, path := range paths {
		data, err := os.ReadFile(resolveHostSymlink(path))
		if err != nil {
			continue
		}
		for {
			var block *pem.Block
			block, data = pem.Decode(data)
			if block == nil {
				break
			}
			if block.Type == "CERTIFICATE" {
				certs = append(certs, block.Bytes)
			}
		}
	}
	return certs
}
