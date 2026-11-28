package cli

import (
	"context"
	"fmt"
	"runtime"
	"runtime/debug"
)

// Version is set at build time with -ldflags "-X
// github.com/Rotaseer/CLI-v2/internal/cli.Version=v1.2.3". When it is empty the
// module version from the build info is used, which go install sets.
var Version string

const versionHeader = `Usage: rotaseer version

Prints the version of rotaseer, the Go version it was built with, and the
platform.
`

func runVersion(_ context.Context, e *env, args []string) int {
	fs := newFlagSet(e, "version", versionHeader)
	rest, code, ok := fs.parse(args)
	if !ok {
		return code
	}
	if len(rest) != 0 {
		return fs.usageError("takes no arguments")
	}
	fmt.Fprintf(e.stdout, "rotaseer %s %s %s/%s\n", version(), runtime.Version(), runtime.GOOS, runtime.GOARCH)
	return exitOK
}

func version() string {
	if Version != "" {
		return Version
	}
	if info, ok := debug.ReadBuildInfo(); ok && info.Main.Version != "" {
		return info.Main.Version
	}
	return "(devel)"
}
