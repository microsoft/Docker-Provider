package lib

import (
	"errors"
	"io/ioutil"
	"net/url"
	"os"
	"strings"
)

var proxyCertPath = "/etc/ama-logs-secret/PROXYCERT.crt"

func GetProxyEndpoint() (string, error) {
	amaLogsProxySecretPath := "/etc/ama-logs-secret/PROXY"
	proxyConfig, err := ioutil.ReadFile(amaLogsProxySecretPath)
	if err != nil {
		return "", err
	}
	return strings.TrimSpace(string(proxyConfig)), nil
}

// StripURLFromError drops the input URL that url.Parse embeds in its errors, since a proxy URL may contain credentials
func StripURLFromError(err error) error {
	var urlErr *url.Error
	if errors.As(err, &urlErr) {
		return urlErr.Err
	}
	return err
}

func IsProxyCACertConfigured() bool {
	_, err := os.Stat(proxyCertPath)
	return err == nil
}

func IsIgnoreProxySettings() bool {
	return strings.ToLower(os.Getenv("IGNORE_PROXY_SETTINGS")) == "true"
}
