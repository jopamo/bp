# Distributed under the terms of the GNU General Public License v2

inherit meson

DESCRIPTION="Implementation of the ucontext API"
HOMEPAGE="https://github.com/kaniini/libucontext"
SNAPSHOT=e308a36964a940b38469bfedfd3efc9f91adb660
SRC_URI="https://github.com/kaniini/libucontext/archive/${SNAPSHOT}.tar.gz -> ${PN}-${SNAPSHOT}.tar.gz"
S="${WORKDIR}/${PN}-${SNAPSHOT}"

LICENSE="ISC"
SLOT="0"
KEYWORDS="amd64 arm64"

src_configure() {
	local emesonargs=(
		-Ddocs=false
		-Dexport_unprefixed=true
		-Dfreestanding=false
		-Dbuild_posix=true
	)
	meson_src_configure
}
