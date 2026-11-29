# Distributed under the terms of the GNU General Public License v2

inherit meson python-single-r1

DESCRIPTION="a fast cryptographic hash function"
HOMEPAGE="https://github.com/jopamo/b3"

SNAPSHOT=655622912ebadbfd780475bf3dba7a7dbc751aae
SRC_URI="https://github.com/jopamo/b3/archive/${SNAPSHOT}.tar.gz -> b3-${SNAPSHOT}.tar.gz"
S="${WORKDIR}/b3-${SNAPSHOT}"

LICENSE="|| ( CC0-1.0 Apache-2.0 )"
SLOT="0"
KEYWORDS="amd64 arm64"

IUSE="static_lib shared static_bin test"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

RESTRICT="!test? ( test )"

DEPEND="${PYTHON_DEPS}"
RDEPEND="${PYTHON_DEPS}"
BDEPEND="
	${PYTHON_DEPS}
	$(python_gen_cond_dep '>=dev-pypi/cython-3.0[${PYTHON_USEDEP}]')
"

pkg_setup() {
	python-single-r1_pkg_setup
}

src_prepare() {
	cp "${FILESDIR}/b3-cat" "${S}/" || die "Failed to copy v3-cat"
	cp "${FILESDIR}/dedup_symlink" "${S}/" || die "Failed to copy dedup_symlink"
    sed -i "s/VERSION/${PV}/g" "${S}/src/b3sum.c" || die "Failed to replace VERSION in b3sum.c"
    sed -i "s/VERSION/${PV}/g" "${S}/meson.build" || die "Failed to replace VERSION in meson.build"

    default
}

src_configure() {
	export CYTHON="${PYTHON} -m cython"
	local emesonargs=(
		-Dpython_bindings=true
	)
	meson_src_configure
}

src_install() {
    meson_src_install

    dobin dedup_symlink
    dobin b3-cat
}
