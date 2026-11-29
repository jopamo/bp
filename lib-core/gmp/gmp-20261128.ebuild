# Distributed under the terms of the GNU General Public License v2

inherit autotools toolchain-funcs flag-o-matic qa-policy

DESCRIPTION="Library for arbitrary-precision arithmetic on different type of numbers"
HOMEPAGE="https://gmplib.org/ https://github.com/jopamo/gmp"

SNAPSHOT=d8670322f04920502b43d0b50dd265d90ee4265d
SRC_URI="https://github.com/jopamo/gmp/archive/${SNAPSHOT}.tar.gz -> ${PN}-${SNAPSHOT}.tar.gz"
S="${WORKDIR}/${PN}-${SNAPSHOT}"

LICENSE="|| ( LGPL-3+ GPL-2+ )"
SLOT="0"
KEYWORDS="amd64 arm64"

IUSE="asm pgo static-libs"

DEPEND="
	app-build/m4
	app-compression/xz-utils
"

src_prepare() {
	qa-policy-configure

	default
	eautoreconf
}

src_configure() {
	tc-export CC

	local myconf=(
		--localstatedir="${EPREFIX}"/var/state/gmp
		--enable-shared
		--enable-cxx
    	--enable-fat
		$(use_enable asm assembly)
		$(use_enable static-libs static)
		ABI=64
	)
	ECONF_SOURCE=${S} econf "${myconf[@]}"
}

src_compile() {
	emake

	if use pgo ; then
		emake -j1 -C tune tuneup
		ebegin "Trying to generate tuned data"
		./tune/tuneup | tee gmp.mparam.h.new
		if eend $(( 0 + ${PIPESTATUS[*]/#/+} )) ; then
			mv gmp.mparam.h.new gmp-mparam.h || die
			emake clean
			emake
		fi
	fi
}

src_test() {
	emake check
}

src_install() {
	emake DESTDIR="${D}" install
	qa-policy-install

	# this requires libgmp
	local la="${ED}/usr/lib/libgmpxx.la"
	use static-libs \
		&& sed -i 's:/[^ ]*/libgmp.la:-lgmp:' "${la}" \
		|| rm -f "${la}"
}
