# Distributed under the terms of the GNU General Public License v2

inherit autotools qa-policy

DESCRIPTION="Multi-format archive and compression library"
HOMEPAGE="http://www.libarchive.org/"
SNAPSHOT=06cfd347046ed5fc9aaeca95c7a8f5e7073923d9
SRC_URI="https://github.com/libarchive/libarchive/archive/${SNAPSHOT}.tar.gz -> ${PN}-${SNAPSHOT}.tar.gz"
S=${WORKDIR}/libarchive-${SNAPSHOT}

LICENSE="BSD BSD-2 BSD-4 public-domain"
SLOT="0"
KEYWORDS="amd64 arm64"

IUSE="acl bsdtar bzip2 expat lz4 ssl static-libs xattr zlib zstd"

QA_CONFIG_IMPL_DECL_SKIP=(
	# OpenSSL SHA* probe checks in upstream configure trigger implicit
	# declaration warnings in this snapshot.
	SHA256_Init
	SHA256_Update
	SHA256_Final
	SHA384_Init
	SHA384_Update
	SHA384_Final
	SHA512_Init
	SHA512_Update
	SHA512_Final
)

DEPEND="
	app-compression/xz-utils
	!expat? ( lib-core/libxml2 )
	acl? ( app-core/acl )
	bzip2? ( app-compression/bzip2 )
	expat? ( lib-core/expat )
	lz4? ( app-compression/lz4 )
	ssl? ( virtual/ssl )
	xattr? ( app-core/attr )
	zlib? ( lib-core/zlib )
	zstd? ( app-compression/zstd )
"
RDEPEND="${DEPEND}"

PATCHES=(
	"${FILESDIR}/libarchive-optional-legacy-digests.patch"
	"${FILESDIR}/libarchive-lzop-test-capability.patch"
)

src_prepare() {
	default
	eautoreconf
}

src_configure() {
	qa-policy-configure
	local myconf=(
		$(use_enable acl)
		$(use_enable bsdtar)
		$(use_enable static-libs static)
		$(use_enable xattr)
		$(use_with !expat xml2)
		$(use_with bzip2 bz2lib)
		$(use_with expat)
		$(use_with lz4)
		--without-nettle
		$(use_with ssl openssl)
		$(use_with zlib)
		$(use_with zstd)
		--disable-bsdcat
		--disable-bsdcpio
		--with-iconv
		--with-lzma
		--without-lzo2
	)
	if use ssl; then
		# virtual/ssl selects Vesk. Its EVP symbols do not imply support.
		myconf+=( --disable-md5 --disable-rmd160 )
	fi
	ECONF_SOURCE="${S}" econf "${myconf[@]}"
}

src_install() {
	default
	qa-policy-install
}
