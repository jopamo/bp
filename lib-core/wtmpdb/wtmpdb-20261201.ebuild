# Distributed under the terms of the GNU General Public License v2

inherit meson doins flag-o-matic

DESCRIPTION="Y2038 safe wtmp implementation as PAM module using sqlite as database"
HOMEPAGE="https://github.com/thkukuk/wtmpdb"
SNAPSHOT=33fe03bad30243f588f588416e81acea9ca669db
SRC_URI="https://github.com/thkukuk/wtmpdb/archive/${SNAPSHOT}.tar.gz -> ${PN}-${SNAPSHOT}.tar.gz"
S="${WORKDIR}/${PN}-${SNAPSHOT}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64 arm64"

PATCHES=( "${FILESDIR}/wtmpdb-basics-stdbool.patch" )

src_prepare() {
	default

	# Upstream map exports pam_sm_chauthtok, but this PAM module does not define it
	# lld rejects stale version-script exports instead of silently ignoring them
	sed -i '/pam_sm_chauthtok;/d' src/pam_wtmpdb.map || die
}

src_configure() {
	append-flags -D_GNU_SOURCE
	append-cflags -include unistd.h

	local emesonargs=(
    	-D man=disabled
    	-D wtmpdbd=enabled
    	-D compat-symlink=true
	)
	meson_src_configure
}

src_install() {
	meson_src_install

	dobin "${FILESDIR}"/who
	dobin "${FILESDIR}"/w
}

pkg_postinst() {
	sysusers_process
	tmpfiles_process

	systemctl enable --now \
    wtmpdb-update-boot.service \
    wtmpdb-rotate.timer      \
    wtmpdbd.socket
}
