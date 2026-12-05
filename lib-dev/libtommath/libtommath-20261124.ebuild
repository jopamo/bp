# Distributed under the terms of the GNU General Public License v2

inherit cmake

DESCRIPTION="portable number theoretic multiple-precision integer library"
HOMEPAGE="https://github.com/libtom/libtommath"

SNAPSHOT=8bbe83d6b15696444ce8383386b58b9568879ea7
SRC_URI="https://github.com/libtom/libtommath/archive/${SNAPSHOT}.tar.gz -> ${PN}-${SNAPSHOT}.tar.gz"
S="${WORKDIR}/${PN}-${SNAPSHOT}"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64 arm64"
