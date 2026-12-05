# Distributed under the terms of the GNU General Public License v2

BRANCH_NAME="core-$(ver_cut 1)-$(ver_cut 2)-branch"

inherit autotools

DESCRIPTION="tcltk/tcl - Tool Command Language"
HOMEPAGE="http://www.tcl.tk/"
SNAPSHOT=ac27bba16332b704a1d1f1738c0894b362cad6d5
SRC_URI="https://github.com/tcltk/tcl/archive/${SNAPSHOT}.tar.gz -> ${PN}-${SNAPSHOT}.tar.gz"
S=${WORKDIR}/tcl-${SNAPSHOT}/unix

LICENSE="tcltk"
SLOT="0"
KEYWORDS="amd64 arm64"
IUSE="test"

DEPEND="lib-core/zlib"

QA_CONFIG_IMPL_DECL_SKIP=(
	stat64
)

PATCHES=(
	"${FILESDIR}"/${PN}-8.6.8-conf.patch
	"${FILESDIR}"/${PN}-8.6.9-include-spec.patch
)

src_prepare() {
	default
	pushd "${S%/*}" >/dev/null || die
	eapply "${FILESDIR}"/${PN}-async-socket-replacement.patch
	eapply "${FILESDIR}"/${PN}-test-sandbox-environment.patch
	eapply "${FILESDIR}"/${PN}-zlib-round-trip-tests.patch
	eapply "${FILESDIR}"/${PN}-test-musl-locale.patch
	popd >/dev/null || die
	eautoreconf
}

src_configure() {
	ECONF_SOURCE=${S} econf --enable-64bit
}

src_test() {
	local -x TCL_TEST_LIBC="${ELIBC}"
	ERROR_ON_FAILURES=1 emake test
}

src_install() {
	emake INSTALL_ROOT="${ED}" install install-private-headers

	local v1=$(ver_cut 1-2)

	dosym -r /usr/bin/tclsh${v1} /usr/bin/tclsh

	for x in lib${PN}${v1}.so.1 lib${PN}.so lib${PN}.so.${v1}.0 ; do
		dosym -r /usr/lib/lib${PN}${v1}.so /usr/lib/${x}
	done

	patchelf --set-soname lib${PN}.so.${v1}.0 "${ED}"/usr/lib/lib${PN}${v1}.so

	 _tclver=$(ver_cut 1-2)
    sed -i "s#${S}/unix#/usr/lib#" "${ED}/usr/lib/tclConfig.sh"
    sed -i "s#${S}#/usr/include#" "${ED}/usr/lib/tclConfig.sh"
    sed -i "s#'{/usr/lib} '#'/usr/lib/tcl${_tclver}'#" "${ED}/usr/lib/tclConfig.sh"
    sed -i "s#TCL_SRC_DIR='${S%/*}'#TCL_SRC_DIR='/usr/include/tcl${_tclver}'#" "${ED}/usr/lib/tclConfig.sh"

    dosym -r /usr/lib/pkgconfig/tcl.pc /usr/lib/pkgconfig/tcl$(ver_cut 1)$(ver_cut 2).pc
}
