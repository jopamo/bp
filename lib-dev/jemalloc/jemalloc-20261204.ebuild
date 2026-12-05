# Distributed under the terms of the GNU General Public License v2

inherit autotools qa-policy toolchain-funcs

DESCRIPTION="Jemalloc is a general-purpose scalable concurrent allocator"
HOMEPAGE="http://jemalloc.net/ https://github.com/jemalloc/jemalloc"
SNAPSHOT=efcb1ab679c3c1698d872e70a258735b17e97858
SRC_URI="https://github.com/jemalloc/jemalloc/archive/${SNAPSHOT}.tar.gz -> jemalloc-${SNAPSHOT}.tar.gz"
S="${WORKDIR}/jemalloc-${SNAPSHOT}"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64 arm64"

IUSE="debug lazy-lock static-libs stats xmalloc"

PATCHES=( "${FILESDIR}/jemalloc-failing-new-header.patch" )

QA_CONFIG_IMPL_DECL_SKIP=(
	clock_gettime_nsec_np
	syscall
)

src_prepare() {
	qa-policy-configure
	echo "5.3.0-0-g${SNAPSHOT}" > "${S}/VERSION"
	default
	eautoreconf

	touch doc/jemalloc.{html,3}
}

src_configure() {
	local myconf=(
		$(use_enable static-libs static)
		$(use_enable debug)
		$(use_enable lazy-lock)
		$(use_enable stats)
		$(use_enable xmalloc)
		--disable-syscall
	)
	# musl exposes sbrk(), but rejects attempts to grow the break.
	use elibc_musl && myconf+=( --disable-dss )
	ECONF_SOURCE=${S} econf "${myconf[@]}"
}

src_install() {
	default
	qa-policy-install
}
