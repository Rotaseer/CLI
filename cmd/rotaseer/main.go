// Command rotaseer is the Rotaseer CLI: file encryption, ESO conversion and
// direct access to the remote stores of a source.
package main

import (
	"context"
	"os"
	"os/signal"
	"syscall"

	"github.com/Rotaseer/CLI-v2/internal/cli"
)

func main() {
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	code := cli.Run(ctx, os.Args[1:], os.Stdout, os.Stderr)
	stop()
	os.Exit(code)
}
