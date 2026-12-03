# Distributed under the terms of the GNU General Public License v2

inherit meson qa-policy

DESCRIPTION="Native C HTML, DOM, and CSS parser library"
HOMEPAGE="https://github.com/jopamo/lxa2"
SNAPSHOT=ac3e56d424d36efde1ac5ca9a87903ae6ad139e6
SRC_URI="https://github.com/jopamo/lxa2/archive/${SNAPSHOT}.tar.gz -> ${PN}-${SNAPSHOT}.tar.gz"
S="${WORKDIR}/lxa2-${SNAPSHOT}"

LICENSE="MIT BSD-3"
SLOT="0"
KEYWORDS="amd64 arm64"

IUSE="static-libs"

src_configure() {
	qa-policy-configure
	local emesonargs=(
		-Ddefault_library=$(usex static-libs both shared)
	)
	meson_src_configure
}

src_install() {
	meson_src_install
	qa-policy-install
}
