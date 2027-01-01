package main

import (
    "bytes"
    "fmt"
    "io"
    "os"
    "unicode/utf8"
)

func main() {
    if len(os.Args) != 2 {
        fail()
    }
    command := os.Args[1]
    switch command {
    case "bytes", "points", "breaks", "digits", "present":
    default:
        fail()
    }
    data, err := io.ReadAll(os.Stdin)
    if err != nil {
        fmt.Fprintln(os.Stderr, err)
        os.Exit(74)
    }
    switch command {
    case "bytes":
        fmt.Println(len(data))
    case "points":
        fmt.Println(utf8.RuneCount(data))
    case "breaks":
        fmt.Println(bytes.Count(data, []byte{10}))
    case "digits":
        n := 0
        for _, b := range data {
            if '0' <= b && b <= '9' {
                n++
            }
        }
        fmt.Println(n)
    case "present":
        if len(data) == 0 {
            os.Exit(1)
        }
    }
}

func fail() {
    fmt.Fprintln(os.Stderr, "usage error")
    os.Exit(64)
}
