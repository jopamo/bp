# Distributed under the terms of the GNU General Public License v2

BRANCH_NAME="$(ver_cut 1-2).x"

inherit cmake qa-policy

DESCRIPTION="EXIF, IPTC and XMP metadata C++ library and command line utility"
HOMEPAGE="http://www.exiv2.org/"
SNAPSHOT=b0859fc61fea5dedfc898aece6b15893ddf4314e
SRC_URI="https://github.com/Exiv2/exiv2/archive/${SNAPSHOT}.tar.gz -> ${PN}-${SNAPSHOT}.tar.gz"
S="${WORKDIR}/exiv2-${SNAPSHOT}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64 arm64"

IUSE="png static-libs webready xmp"

PATCHES=(
	"${FILESDIR}/${PN}-copy-lens-fixture.patch"
	"${FILESDIR}/${PN}-include-ctime.patch"
)

DEPEND="
	lib-misc/inih
	png? ( lib-core/zlib )
	webready? (
		lib-net/libssh
		app-net/curl
	)
	xmp? ( lib-core/expat )
"

src_configure() {
	qa-policy-configure
	local mycmakeargs=(
		-DEXIV2_ENABLE_NLS=NO
		-DEXIV2_ENABLE_PNG=$(usex png)
		-DEXIV2_ENABLE_CURL=$(usex webready)
		-DEXIV2_ENABLE_SSH=$(usex webready)
		-DEXIV2_ENABLE_WEBREADY=$(usex webready)
		-DEXIV2_ENABLE_XMP=$(usex xmp)
	)
	cmake_src_configure
}

src_install() {
	cmake_src_install
	qa-policy-install
}
