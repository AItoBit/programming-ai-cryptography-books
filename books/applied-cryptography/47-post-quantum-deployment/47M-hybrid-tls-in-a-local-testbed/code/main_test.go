package main

import (
	"crypto/tls"
	"crypto/x509"
	"errors"
	"fmt"
	"io"
	"net"
	"testing"
)

type partial struct{ net.Conn }

func (partial) Read([]byte) (int, error)  { return 3, io.EOF }
func (partial) Write([]byte) (int, error) { return 2, io.ErrShortWrite }

func TestByteAccounting(t *testing.T) {
	c := &counted{Conn: partial{}}
	if _, err := c.Read(make([]byte, 9)); !errors.Is(err, io.EOF) {
		t.Fatal(err)
	}
	if _, err := c.Write(make([]byte, 9)); !errors.Is(err, io.ErrShortWrite) {
		t.Fatal(err)
	}
	if c.readBytes != 3 || c.writtenBytes != 2 {
		t.Fatalf("counted read=%d written=%d", c.readBytes, c.writtenBytes)
	}
}

func TestGroupsAndCertificateErrors(t *testing.T) {
	if group, err := allowedGroup("X25519MLKEM768"); err != nil || group != tls.CurveID(4588) {
		t.Fatalf("bad hybrid ID: %d %v", group, err)
	}
	if _, err := allowedGroup("automatic"); err == nil {
		t.Fatal("unexpected default negotiation")
	}
	if got := classify(fmt.Errorf("chain: %w", x509.UnknownAuthorityError{})); got != "trust" {
		t.Fatal(got)
	}
	if got := classify(x509.HostnameError{Certificate: &x509.Certificate{}, Host: "other"}); got != "hostname" {
		t.Fatal(got)
	}
}
