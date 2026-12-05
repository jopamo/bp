# Distributed under the terms of the GNU General Public License v2

inherit linux-info autotools qa-policy

DESCRIPTION="Open source read-write NTFS driver that runs under FUSE"
HOMEPAGE="http://www.tuxera.com/community/ntfs-3g-download/"

if [[ ${PV} == *9999 ]]; then
	EGIT_REPO_URI="https://github.com/tuxera/ntfs-3g.git"
	inherit git-r3
else
SNAPSHOT=ff38bd642136e0ed96bf9e6627245dd054c16703
	SRC_URI="https://github.com/tuxera/ntfs-3g/archive/${SNAPSHOT}.tar.gz -> ${PN}-${SNAPSHOT}.tar.gz"
	S=${WORKDIR}/ntfs-3g-${SNAPSHOT}
fi

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64 arm64"

IUSE="acl debug +ntfsdecrypt +ntfsprogs static-libs suid xattr"

DEPEND="
	app-core/attr
	app-fs/fuse
	ntfsdecrypt? (
		app-crypto/vesk
		virtual/gnutls
	)"

pkg_setup() {
	CONFIG_CHECK="~FUSE_FS"
	FUSE_FS_WARNING="You need to have FUSE module built to use ntfs-3g"
	linux-info_pkg_setup
}

src_prepare() {
	sed -i -e "s/2021.8.22/${PV}/g" "configure.ac" || die

	eautoreconf
	default
	# Install the aliases alongside their binaries and use relative targets.
	sed -i \
		-e 's:/sbin:$(bindir):g' \
		-e 's:"$(rootbindir)/ntfs-3g":"ntfs-3g":' \
		-e 's:"$(rootbindir)/lowntfs-3g":"lowntfs-3g":' \
		src/Makefile.in || die
	sed -i \
		-e 's:/sbin:$(sbindir):g' \
		-e 's:$(sbindir)/mkntfs $(DESTDIR):mkntfs $(DESTDIR):' \
		ntfsprogs/Makefile.in || die
	sed -i \
		-e 's:$(rootbindir):$(bindir):g' \
		{libntfs-3g,src}/Makefile.in || die
}

src_configure() {
	qa-policy-configure
	local myconf=(
		$(use_enable acl posix-acls)
		$(use_enable debug)
		$(use_enable ntfsdecrypt crypto)
		$(use_enable ntfsprogs quarantined)
		$(use_enable ntfsprogs)
		$(use_enable static-libs static)
		$(use_enable xattr xattr-mappings)
		--disable-ldconfig
		--enable-extras
	)
	ECONF_SOURCE=${S} econf "${myconf[@]}"
}

src_install() {
	default
	qa-policy-install
}
