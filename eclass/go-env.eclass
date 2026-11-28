# Distributed under the terms of the GNU General Public License v2

# @ECLASS: go-env.eclass
# @MAINTAINER:
# 1g4 Project <1g4@example.org>
# @SUPPORTED_EAPIS: 7 8
# @BLURB: Environment setup for Go packages


if [[ -z ${_GO_ENV_ECLASS:-} ]]; then
_GO_ENV_ECLASS=1

inherit flag-o-matic toolchain-funcs

# @FUNCTION: go-env_set_compile_environment
# @DESCRIPTION:
# Set up CGO_* and GOARCH variables.
go-env_set_compile_environment() {
	local goarch
	goarch=$(go-env_goarch) || die "go-env: unsupported Go target ${CTARGET:-${CHOST:-<unset>}}"
	tc-export CC CXX PKG_CONFIG

	export GOARCH="${goarch}"
	export CGO_CFLAGS="${CGO_CFLAGS:-${CFLAGS-}}"
	export CGO_CPPFLAGS="${CGO_CPPFLAGS:-${CPPFLAGS-}}"
	export CGO_CXXFLAGS="${CGO_CXXFLAGS:-${CXXFLAGS-}}"
	export CGO_LDFLAGS="${CGO_LDFLAGS:-${LDFLAGS-}}"
}

# @FUNCTION: go-env_goarch
# @USAGE: [target]
# @DESCRIPTION:
# Convert a toolchain target to a GOARCH.
go-env_goarch() {
	local target cpu

	target=${1:-${CTARGET:-${CHOST:-}}}
	cpu=${target%%-*}

	# Go architecture names differ from package-manager architecture names.
	case ${cpu} in
		i?86)			echo 386 ;;
		x86_64|amd64)		echo amd64 ;;
		aarch64*be|arm*b*)	return 1 ;;
		aarch64|arm64)		echo arm64 ;;
		arm*)			echo arm ;;
		loongarch64|loong64)	echo loong64 ;;
		mips64*l*)		echo mips64le ;;
		mips64*)		echo mips64 ;;
		mips*l*)		echo mipsle ;;
		mips*)			echo mips ;;
		powerpc64le|ppc64le)	echo ppc64le ;;
		powerpc64|ppc64)	echo ppc64 ;;
		riscv64*)		echo riscv64 ;;
		s390x)			echo s390x ;;
		*)			return 1 ;;
	esac
}

fi
