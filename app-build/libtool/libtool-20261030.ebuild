# Distributed under the terms of the GNU General Public License v2

SNAPSHOT=181de9efcf38425a4d04561134615343dc893fcb
LIBTOOL_VERSION=2.6.2.6
# Upstream generates .serial from `git log --pretty=oneline | wc -l` when
# making a dist tarball. GitHub snapshots omit that file, so seed the snapshot
# with the serial for this commit to keep ltversion.m4 valid for aclocal.
LIBTOOL_SERIAL=4553
LIBTOOL_BOOTSTRAP_SNAPSHOT=a42785aaa63db8a824292f87bc1a3f8863942601

DESCRIPTION="A shared library tool for developers"
HOMEPAGE="https://www.gnu.org/software/libtool/"

SRC_URI="
	https://github.com/1g4-mirror/libtool/archive/${SNAPSHOT}.tar.gz -> ${PN}-${SNAPSHOT}.tar.gz
	https://github.com/gnulib-modules/bootstrap/archive/${LIBTOOL_BOOTSTRAP_SNAPSHOT}.tar.gz -> ${PN}-bootstrap-${LIBTOOL_BOOTSTRAP_SNAPSHOT}.tar.gz
	https://www.gnu.org/licenses/old-licenses/lgpl-2.1.txt -> ${PN}-COPYING.LESSERv2
"
S="${WORKDIR}/${PN}-${SNAPSHOT}"
S_BOOTSTRAP="${WORKDIR}/bootstrap-${LIBTOOL_BOOTSTRAP_SNAPSHOT}"

inherit qa-policy gl

SRC_URI+=" ${GL_SRC_URI}"

LICENSE="GPL-2+ LGPL-2+ FDL-1.3+"
SLOT="2"
KEYWORDS="amd64 arm64"

IUSE="static-libs"

BDEPEND="
	app-build/gnuconfig
	app-build/autoconf
	app-build/automake
	app-build/texinfo
	app-core/help2man
"

# This ebuild is expected to build without network access.

_libtool_prepare_gnulib() {
	gl_stage_gnulib
	# The filtered gnulib tree omits the license distributed by libtoolize.
	cp "${DISTDIR}/${PN}-COPYING.LESSERv2" gnulib/doc/COPYING.LESSERv2 || die
}

_libtool_prepare_bootstrap() {
	rm -rf gl-mod/bootstrap || die
	mkdir -p gl-mod || die
	cp -a "${S_BOOTSTRAP}" gl-mod/bootstrap || die

	# Avoid any runtime dependency on git from bootstrap logic.
	rm -rf gl-mod/bootstrap/.git gl-mod/bootstrap/.gitmodules gl-mod/bootstrap/.gitignore || die
}

_libtool_write_version_texi() {
	local ts updated

	ts="${PV:0:4}-${PV:4:2}-${PV:6:2}"
	updated=$(LC_ALL=C date -d "${ts}" '+%B %Y') || die

	cat > doc/version.texi <<-EOF || die
		@set VERSION ${LIBTOOL_VERSION}
		@set UPDATED "${updated}"
	EOF

	printf '%s\n' "${LIBTOOL_VERSION}" > .tarball-version || die
	printf '%s\n' "${LIBTOOL_SERIAL}" > .serial || die
}

src_prepare() {
	_libtool_prepare_gnulib
	_libtool_prepare_bootstrap
	_libtool_write_version_texi

	eapply "${FILESDIR}/libtool-subproject-macro-path.patch"
	eapply "${FILESDIR}/libtool-test-fixtures.patch"
	eapply "${FILESDIR}/libtool-template-as-needed.patch"
	eapply "${FILESDIR}/libtool-bootstrap-without-awk-system.patch"

	sed -i '/^AM_INIT_AUTOMAKE/a AM_MAINTAINER_MODE([disable])' configure.ac || die
	sed -i '/^AM_INIT_AUTOMAKE/a AM_MAINTAINER_MODE([disable])' libltdl/configure.ac || die

	export GIT=:
	./bootstrap --skip-git || die

	default
}

src_configure() {
	# Do not hardcode the full path to sed, just rely on $PATH
	export ac_cv_path_SED="$(basename "$(type -P sed)")"

	qa-policy-configure
	local myconf=(
		$(use_enable static-libs static)
	)
	ECONF_SOURCE=${S} econf "${myconf[@]}"
}

src_test() {
	# bx ash is still under development. Test the supported host shell.
	export GL_ALL_SHELLS=bash
	# The gnulib shell tests share conftest.* during tool detection.
	emake -j1 check
}

src_install() {
	default

	find "${ED}"/usr/lib -type f -name '*.la' -delete || die

	qa-policy-install
}
