package main

import (
    "fmt"
    "net"
    "net/http"
    "strconv"
    "strings"
    "time"
)

func total(price, quantity int64) int64 {
    subtotal := price * quantity
    if quantity >= 3 {
        subtotal -= subtotal / 10
    }
    return subtotal
}

func quote(w http.ResponseWriter, r *http.Request) {
    parts := strings.Split(r.URL.Path, "/")
    if len(parts) != 4 || parts[1] != "price" {
        http.Error(w, "bad path", http.StatusBadRequest)
        return
    }
    price, e := strconv.ParseInt(parts[2], 10, 64)
    quantity, f := strconv.ParseInt(parts[3], 10, 64)
    if e != nil || f != nil || price < 0 || price > 1000000 || quantity < 1 || quantity > 100 {
        http.Error(w, "bad input", http.StatusBadRequest)
        return
    }
    fmt.Fprintf(w, "%d\n", total(price, quantity))
}

func main() {
    listener, err := net.Listen("tcp", "127.0.0.1:0")
    if err != nil { panic(err) }
    fmt.Println(listener.Addr().String())
    server := &http.Server{Handler: http.HandlerFunc(quote), ReadHeaderTimeout: 3 * time.Second}
    if err := server.Serve(listener); err != nil { panic(err) }
}
