package main

import (
	"context"
	"crypto/tls"
	"net"
	"net/http"
	"net/http/httptest"
	"sync/atomic"
	"testing"
)

func Test_validateAMCSRedirectEndpoint(t *testing.T) {
	const mcs = "monitor.azure.com"
	tests := []struct {
		name  string
		raw   string
		mcs   string
		want  string
		valid bool
	}{
		{"private link endpoint", "https://dce-abc.eastus-1.handler.control.monitor.azure.com", mcs, "https://dce-abc.eastus-1.handler.control.monitor.azure.com", true},
		{"trailing slash normalized", "https://dce-abc.eastus-1.handler.control.monitor.azure.com/", mcs, "https://dce-abc.eastus-1.handler.control.monitor.azure.com", true},
		{"explicit 443 normalized", "https://x.handler.control.monitor.azure.com:443", mcs, "https://x.handler.control.monitor.azure.com", true},
		{"mixed case host", "https://X.Handler.Control.Monitor.Azure.com", mcs, "https://x.handler.control.monitor.azure.com", true},
		{"sovereign cloud", "https://x.handler.control.monitor.azure.us", "monitor.azure.us", "https://x.handler.control.monitor.azure.us", true},
		{"empty", "", mcs, "", false},
		{"no mcs endpoint configured", "https://x.handler.control.monitor.azure.com", "", "", false},
		{"plain http", "http://x.handler.control.monitor.azure.com", mcs, "", false},
		{"loopback http", "http://127.0.0.1:8080", mcs, "", false},
		{"foreign host", "https://attacker.example", mcs, "", false},
		{"foreign host with suffix as prefix", "https://x.handler.control.monitor.azure.com.attacker.example", mcs, "", false},
		{"suffix without label boundary", "https://evilcontrol.monitor.azure.com", mcs, "", false},
		{"userinfo host confusion", "https://x.handler.control.monitor.azure.com@attacker.example", mcs, "", false},
		{"userinfo present", "https://user:pw@x.handler.control.monitor.azure.com", mcs, "", false},
		{"non default port", "https://x.handler.control.monitor.azure.com:8443", mcs, "", false},
		{"path", "https://x.handler.control.monitor.azure.com/extra", mcs, "", false},
		{"query", "https://x.handler.control.monitor.azure.com?a=b", mcs, "", false},
		{"empty query marker", "https://x.handler.control.monitor.azure.com?", mcs, "", false},
		{"fragment", "https://x.handler.control.monitor.azure.com#f", mcs, "", false},
		{"backslash", "https://attacker.example\\@x.handler.control.monitor.azure.com", mcs, "", false},
		{"control characters", "https://x.handler.control.monitor.azure.com\r\nX: y", mcs, "", false},
		{"whitespace", "https://x.handler.control.monitor.azure.com ", mcs, "", false},
		{"double dot", "https://x..handler.control.monitor.azure.com", mcs, "", false},
		{"scheme relative", "//x.handler.control.monitor.azure.com", mcs, "", false},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got, ok := validateAMCSRedirectEndpoint(tt.raw, tt.mcs)
			if ok != tt.valid || got != tt.want {
				t.Fatalf("validateAMCSRedirectEndpoint(%q, %q) = (%q, %v); want (%q, %v)", tt.raw, tt.mcs, got, ok, tt.want, tt.valid)
			}
		})
	}
}

// Drives the real 421 handling in both token helpers against a local TLS server that is
// reached through a dialer override, and asserts an untrusted redirect header is neither
// cached nor followed (no second request, no bearer token sent elsewhere).
func Test_421RedirectHeaderRejected(t *testing.T) {
	var hits int32
	srv := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		atomic.AddInt32(&hits, 1)
		w.Header().Set("x-ms-agent-config-endpoint", "http://127.0.0.1:1")
		w.WriteHeader(421)
	}))
	defer srv.Close()

	savedClient := HTTPClient
	savedRedirect := AMCSRedirectedEndpoint
	defer func() { HTTPClient = savedClient; AMCSRedirectedEndpoint = savedRedirect }()
	AMCSRedirectedEndpoint = ""
	HTTPClient = http.Client{Transport: &http.Transport{
		TLSClientConfig: &tls.Config{InsecureSkipVerify: true},
		DialContext: func(ctx context.Context, network, _ string) (net.Conn, error) {
			return (&net.Dialer{}).DialContext(ctx, network, srv.Listener.Addr().String())
		},
	}}
	t.Setenv("MCS_ENDPOINT", "monitor.azure.com")
	t.Setenv("AKS_RESOURCE_ID", "/subscriptions/s/resourceGroups/r/providers/Microsoft.ContainerService/managedClusters/c")
	t.Setenv("AKS_REGION", "eastus")
	t.Setenv("OS_TYPE", "linux")

	if _, _, err := getAgentConfiguration("token"); err == nil {
		t.Fatal("getAgentConfiguration: expected error for untrusted redirect header")
	}
	if _, _, err := getIngestionAuthToken("token", "cfg", "ch"); err == nil {
		t.Fatal("getIngestionAuthToken: expected error for untrusted redirect header")
	}
	if AMCSRedirectedEndpoint != "" {
		t.Fatalf("untrusted endpoint was cached: %q", AMCSRedirectedEndpoint)
	}
	if n := atomic.LoadInt32(&hits); n != 2 {
		t.Fatalf("expected exactly one request per call (2), got %d", n)
	}
}
