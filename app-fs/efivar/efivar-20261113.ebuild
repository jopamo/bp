# Distributed under the terms of the GNU General Public License v2

inherit flag-o-matic
SNAPSHOT=349e5ffff281ee1f7155194344a839ef314d45d5

DESCRIPTION="Tools and library to manipulate EFI variables"
HOMEPAGE="https://github.com/rhboot/efivar"
SRC_URI="https://github.com/rhboot/efivar/archive/${SNAPSHOT}.tar.gz -> ${PN}-${SNAPSHOT}.tar.gz"
S=${WORKDIR}/efivar-${SNAPSHOT}

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64 arm64"

IUSE="test"
BDEPEND="test? ( app-fs/grub )"

PATCHES=(
	"${FILESDIR}/${PN}-local-stringification.patch"
	"${FILESDIR}/${PN}-test-dp-local-token-paste.patch"
)

src_prepare() {
	filter-flags -Wl,-z,defs
	default
	sed -i 's/\ docs//g' "Makefile" || die
	#sed -i "s|gcc|cc|g" "efivar.spec.in" || die
}

src_compile() {
	#sed -i "s|gcc|cc|g" "src/include/defaults.mk" || die
	emake libdir="/usr/lib/" \
		bindir="/usr/bin/" \
		mandir="/usr/share/man/" \
		includedir="/usr/include/"
}

src_test() {
	emake GRUB_PREFIX=grub test
}

src_install() {
	emake DESTDIR="${ED}" \
		libdir="/usr/lib/" \
		bindir="/usr/bin/" \
		mandir="/usr/share/man/" \
		includedir="/usr/include/" install -j1 V=1
}
