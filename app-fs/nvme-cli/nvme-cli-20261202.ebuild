# Distributed under the terms of the GNU General Public License v2

inherit meson flag-o-matic

DESCRIPTION="NVMe management command line interface"
HOMEPAGE="https://github.com/linux-nvme/nvme-cli"
SNAPSHOT=3cd30a31351263ee4a91cc03abac0918931d119b
SRC_URI="https://github.com/linux-nvme/nvme-cli/archive/${SNAPSHOT}.tar.gz -> ${PN}-${SNAPSHOT}.tar.gz"
S="${WORKDIR}/${PN}-${SNAPSHOT}"

LICENSE="GPL-2 LGPL-2.1"
SLOT="3"
KEYWORDS="amd64 arm64"

DEPEND="virtual/ssl"

PATCHES=(
	"${FILESDIR}/nvme-cli-mock-glibc-stat64.patch"
	"${FILESDIR}/nvme-cli-mock-ioctl-abi.patch"
	"${FILESDIR}/nvme-cli-libressl-hmac-and-archive-test.patch"
)

filter-flags -Wl,-z,defs
