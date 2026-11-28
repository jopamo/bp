# Distributed under the terms of the GNU General Public License v2

# @ECLASS: tree-sitter-grammar.eclass
# @MAINTAINER:
# jopamo <noop@example.com>
# @SUPPORTED_EAPIS: 8
# @BLURB: Simplified eclass for building Tree-sitter grammars (Linux only)


if [[ -z ${_TREE_SITTER_GRAMMAR_ECLASS:-} ]]; then
_TREE_SITTER_GRAMMAR_ECLASS=1

inherit emoji edo toolchain-funcs

SRC_URI="https://github.com/tree-sitter/${PN}/archive/${TS_PV:-v${PV}}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/${PN}-${TS_PV:-${PV}}"

BDEPEND+=" test? ( dev-util/tree-sitter-cli )"
IUSE+=" test"
RESTRICT+=" !test? ( test )"

# TS_PV allows override for odd tag names
# TS_BINDINGS is a list of language bindings to build, only "python" supported

for _BINDING in "${TS_BINDINGS[@]}"; do
	case ${_BINDING} in
		python)
			DISTUTILS_EXT=1
			DISTUTILS_OPTIONAL=1
			DISTUTILS_USE_PEP517=setuptools
			PYTHON_COMPAT=( python3_{10..12} )
			inherit distutils-r1
			IUSE+=" python"
			REQUIRED_USE+=" python? ( ${PYTHON_REQUIRED_USE} )"
			DEPEND+=" python? ( ${PYTHON_DEPS} )"
			RDEPEND+=" python? ( ${PYTHON_DEPS} >=dev-pypi/tree-sitter-0.21.0[${PYTHON_USEDEP}] )"
			BDEPEND+=" python? ( ${PYTHON_DEPS} ${DISTUTILS_DEPS} dev-pypi/wheel[${PYTHON_USEDEP}] )"
			;;
		*)
			log_err "Unknown binding: ${_BINDING}"
			die "Unknown binding: ${_BINDING}"
			;;
	esac
done
unset _BINDING

# @FUNCTION: _get_tsg_abi_ver
# @INTERNAL
# @DESCRIPTION:
# returns grammar ABI version from parser.c
_get_tsg_abi_ver() {
	local ver
	ver=$(sed -nE 's/^[[:blank:]]*#[[:blank:]]*define[[:blank:]]+LANGUAGE_VERSION[[:blank:]]+([0-9]+)[[:blank:]]*$/\1/p' \
		"${S}/src/parser.c") || return 1
	[[ ${ver} =~ ^[0-9]+$ ]] || return 1
	printf '%s\n' "${ver}"
}

tree-sitter-grammar_src_prepare() {
	log_info "Preparing source"
	default

	local binding
	for binding in "${TS_BINDINGS[@]}"; do
		case ${binding} in
			python)
				if use python; then distutils-r1_src_prepare; fi
				;;
		esac
	done
}

tree-sitter-grammar_src_configure() {
	log_info "Configuring build"
	local binding
	for binding in "${TS_BINDINGS[@]}"; do
		case ${binding} in
			python)
				if use python; then distutils-r1_src_configure; fi
				;;
		esac
	done
}

# @FUNCTION: _tree-sitter-grammar_legacy_compile
# @INTERNAL
# @DESCRIPTION:
# builds grammar as shared library (legacy method)
_tree-sitter-grammar_legacy_compile() {
	local abi soname
	abi=$(_get_tsg_abi_ver) || die "Unable to extract ABI version from ${S}/src/parser.c"
	soname=lib${PN}$(get_libname "${abi}")
	tc-export CC CXX

	local cflags=( ${CFLAGS-} -fPIC -I. -Itree_sitter )
	local cxxflags=( ${CXXFLAGS-} -fPIC -I. -Itree_sitter )
	local ldflags=( ${LDFLAGS-} )

	local objects=( parser.o )
	[[ -f ${S}/src/scanner.c || -f ${S}/src/scanner.cc ]] && objects+=( scanner.o )
	emake -C "${S}/src" CFLAGS="${cflags[*]}" CXXFLAGS="${cxxflags[*]}" "${objects[@]}"

	local link=( "$(tc-getCC)" "${cflags[@]}" )
	[[ -f ${S}/src/scanner.cc ]] && link=( "$(tc-getCXX)" "${cxxflags[@]}" )

	local i
	for i in "${!objects[@]}"; do
		objects[i]="${S}/src/${objects[i]}"
	done

	edo "${link[@]}" "${ldflags[@]}" -shared "${objects[@]}" "-Wl,--soname=${soname}" -o "${WORKDIR}/${soname}"
}

tree-sitter-grammar_src_compile() {
	log_info "Compiling grammar"
	local abi binding
	if [[ -f "${S}/pyproject.toml" ]]; then
		abi=$(_get_tsg_abi_ver) || die "Unable to extract ABI version from ${S}/src/parser.c"
		sed -e "/SONAME_MINOR :=/s/:=.*$/:= ${abi}/" -i "${S}/Makefile" || die
		emake STRIP="" PREFIX="${EPREFIX}/usr" LIBDIR="${EPREFIX}/usr/lib"
	else
		_tree-sitter-grammar_legacy_compile
	fi

	for binding in "${TS_BINDINGS[@]}"; do
		case ${binding} in
			python)
				if use python; then distutils-r1_src_compile; fi
				;;
		esac
	done
}

tree-sitter-grammar_src_test() {
	log_info "Running test suite"
	tree-sitter test || { log_err "Test suite failed"; die; }
}

tree-sitter-grammar_src_install() {
	log_info "Installing"
	local abi soname binding
	if [[ -f "${S}/pyproject.toml" ]]; then
		emake PREFIX="${EPREFIX}/usr" LIBDIR="${EPREFIX}/usr/lib" DESTDIR="${D}/" install
		find "${D}" -name '*.a' -delete || { log_err "Failed to remove static libs"; die; }
	else
		abi=$(_get_tsg_abi_ver) || die "Unable to extract ABI version from ${S}/src/parser.c"
		soname=lib${PN}$(get_libname "${abi}")
		dolib.so "${WORKDIR}/${soname}"
		dosym -r "/usr/lib/${soname}" /usr/lib/lib${PN}$(get_libname)
	fi

	for binding in "${TS_BINDINGS[@]}"; do
		case ${binding} in
			python)
				if use python; then distutils-r1_src_install; fi
				;;
		esac
	done
}

fi

EXPORT_FUNCTIONS src_prepare src_configure src_compile src_test src_install
