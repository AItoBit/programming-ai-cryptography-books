// A local interoperability probe using only Go's standard TLS implementation.
package main

import (
	"crypto/tls"
	"crypto/x509"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"net"
	"os"
	"time"
)

type counted struct {
	net.Conn
	readBytes, writtenBytes int
}

func (c *counted) Read(p []byte) (int, error) {
	n, err := c.Conn.Read(p)
	c.readBytes += n
	return n, err
}

func (c *counted) Write(p []byte) (int, error) {
	n, err := c.Conn.Write(p)
	c.writtenBytes += n
	return n, err
}

type observation struct {
	Success   bool   `json:"success"`
	Category  string `json:"category"`
	Group     uint16 `json:"group"`
	Version   uint16 `json:"version"`
	Suite     string `json:"suite"`
	Chains    int    `json:"verified_chains"`
	Resumed   bool   `json:"resumed"`
	Written   int    `json:"written"`
	Read      int    `json:"read"`
	ElapsedNS int64  `json:"elapsed_ns"`
	Detail    string `json:"detail"`
}

func allowedGroup(name string) (tls.CurveID, error) {
	switch name {
	case "X25519":
		return tls.X25519, nil
	case "X25519MLKEM768":
		return tls.X25519MLKEM768, nil
	default:
		return 0, fmt.Errorf("unsupported lab group %q", name)
	}
}

func classify(err error) string {
	if err == nil {
		return "ok"
	}
	var name x509.HostnameError
	var root x509.UnknownAuthorityError
	switch {
	case errors.As(err, &name):
		return "hostname"
	case errors.As(err, &root):
		return "trust"
	default:
		return "other"
	}
}

func handshake(raw net.Conn, config *tls.Config, client bool) (observation, error) {
	defer raw.Close()
	if err := raw.SetDeadline(time.Now().Add(5 * time.Second)); err != nil {
		return observation{}, err
	}
	count := &counted{Conn: raw}
	var conn *tls.Conn
	if client {
		conn = tls.Client(count, config)
	} else {
		conn = tls.Server(count, config)
	}
	start := time.Now()
	err := conn.Handshake()
	elapsed := time.Since(start)
	state := conn.ConnectionState()
	res := observation{
		Success: err == nil, Category: classify(err), Group: uint16(state.CurveID),
		Version: state.Version, Suite: tls.CipherSuiteName(state.CipherSuite),
		Chains: len(state.VerifiedChains), Resumed: state.DidResume,
		Written: count.writtenBytes, Read: count.readBytes, ElapsedNS: elapsed.Nanoseconds(),
	}
	if err != nil {
		res.Detail = err.Error()
	} else {
		// The accounting window ends before the close notification.
		_ = conn.Close()
	}
	return res, nil
}

func run() error {
	role := flag.String("role", "client", "client or server")
	port := flag.Int("port", 0, "TCP port on IPv4 loopback")
	group := flag.String("group", "X25519MLKEM768", "exactly one permitted group")
	name := flag.String("name", "localhost", "certificate DNS identity")
	ca := flag.String("ca", "", "explicit lab trust anchor")
	cert := flag.String("cert", "", "server certificate")
	key := flag.String("key", "", "server private key")
	flag.Parse()

	curve, err := allowedGroup(*group)
	if err != nil {
		return err
	}
	config := &tls.Config{
		MinVersion: tls.VersionTLS13, MaxVersion: tls.VersionTLS13,
		CurvePreferences: []tls.CurveID{curve}, SessionTicketsDisabled: true,
	}
	encoder := json.NewEncoder(os.Stdout)
	switch *role {
	case "client":
		if *port < 1 || *port > 65535 {
			return errors.New("client requires a valid loopback port")
		}
		pem, err := os.ReadFile(*ca)
		if err != nil {
			return err
		}
		roots := x509.NewCertPool()
		if !roots.AppendCertsFromPEM(pem) {
			return errors.New("CA file contained no readable certificates")
		}
		config.ServerName, config.RootCAs = *name, roots
		raw, err := net.DialTimeout("tcp4", fmt.Sprintf("127.0.0.1:%d", *port), 5*time.Second)
		if err != nil {
			return err
		}
		return encodeHandshake(encoder, raw, config, true)
	case "server":
		pair, err := tls.LoadX509KeyPair(*cert, *key)
		if err != nil {
			return err
		}
		config.Certificates = []tls.Certificate{pair}
		server, err := net.ListenTCP("tcp4", &net.TCPAddr{IP: net.IPv4(127, 0, 0, 1)})
		if err != nil {
			return err
		}
		defer server.Close()
		if err := server.SetDeadline(time.Now().Add(5 * time.Second)); err != nil {
			return err
		}
		if err := encoder.Encode(map[string]int{"port": server.Addr().(*net.TCPAddr).Port}); err != nil {
			return err
		}
		raw, err := server.Accept()
		if err != nil {
			return err
		}
		return encodeHandshake(encoder, raw, config, false)
	default:
		return errors.New("role must be client or server")
	}
}

func encodeHandshake(enc *json.Encoder, raw net.Conn, config *tls.Config, client bool) error {
	res, err := handshake(raw, config, client)
	if err != nil {
		return err
	}
	return enc.Encode(res)
}

func main() {
	if err := run(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
