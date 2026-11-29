# @ECLASS: autotools.eclass
# @SUPPORTED_EAPIS: 7 8
# @BLURB: Regenerates auto* build scripts
# @DESCRIPTION:
# This eclass is for safely handling autotooled software packages that need to
# regenerate their build scripts

if [[ ${_AUTOTOOLS_AUTO_DEPEND+set} == "set" ]] ; then
	# Die if AUTOTOOLS_AUTO_DEPEND changes between inherits
	if [[ ${_AUTOTOOLS_AUTO_DEPEND} != ${AUTOTOOLS_AUTO_DEPEND} ]] ; then
		die "AUTOTOOLS_AUTO_DEPEND changed between inherits; inherit ${ECLASS} first! ${_AUTOTOOLS_AUTO_DEPEND} -> ${AUTOTOOLS_AUTO_DEPEND}"
	fi
fi

if [[ -z ${_AUTOTOOLS_ECLASS} ]] ; then
	_AUTOTOOLS_ECLASS=1


	GNUCONFIG_AUTO_DEPEND=no
	inherit gnuconfig libtool

	: "${AUTOMAKE_DEPEND:=app-build/automake}"
	: "${AUTOCONF_DEPEND:=app-build/autoconf}"

	AUTOTOOLS_DEPEND="
		${GNUCONFIG_DEPEND}
		${AUTOMAKE_DEPEND}
		${AUTOCONF_DEPEND}
		${_libtool_atom}
	"
	[[ ${WANT_LIBTOOL:-} != none ]] &&
		AUTOTOOLS_DEPEND+=" app-build/libtool"
	RDEPEND=""

	: "${AUTOTOOLS_AUTO_DEPEND:=yes}"
	[[ ${AUTOTOOLS_AUTO_DEPEND} != "no" ]] && BDEPEND=${AUTOTOOLS_DEPEND}
	_AUTOTOOLS_AUTO_DEPEND=${AUTOTOOLS_AUTO_DEPEND}

	: "${AM_OPTS:=}"
	: "${AT_NOEAUTOHEADER:=}"
	: "${AT_NOEAUTOMAKE:=}"
	: "${AT_NOELIBTOOLIZE:=}"
	: "${AT_M4DIR:=}"
	: "${AT_SYS_M4DIR:=}"

	# --- eautoreconf (main entrypoint) ---
	eautoreconf() {
		einfo "Running eautoreconf in '${PWD}' ..."

		# A trace belongs to this directory and this stage of regeneration.
		# Outside eautoreconf, probes always start with a fresh trace.
		local _at_trace_dir=${PWD} _at_trace_data
		_at_trace_data=$(_autotools_trace)
		_autotools_prepare_dirs

		# run helper tools that may affect aclocal contents
		local i rerun_aclocal=false
		local -a tools=(
			glibgettext false "autotools_run_tool glib-gettextize --copy --force"
			gettext     false "autotools_run_tool --at-missing autopoint --force"
			intltool    false "autotools_run_tool intltoolize --automake --copy --force"
			gtkdoc      false "autotools_run_tool --at-missing gtkdocize --copy"
			gnomedoc    false "autotools_run_tool --at-missing gnome-doc-prepare --copy --force"
			libtool     false "_elibtoolize --auto-ltdl --install --copy --force"
		)

		for (( i = 0; i < ${#tools[@]}; i += 3 )); do
			if _at_uses_${tools[i]}; then
				tools[i+1]=true
				${tools[i+2]}
				_at_trace_data=$(_autotools_trace)
			fi
		done

		eaclocal
		_at_trace_data=$(_autotools_trace)
		_autotools_prepare_dirs

		for (( i = 0; i < ${#tools[@]}; i += 3 )); do
			if ! ${tools[i+1]} && _at_uses_${tools[i]}; then
				${tools[i+2]}
				_at_trace_data=$(_autotools_trace)
				rerun_aclocal=true
			fi
		done

		if ${rerun_aclocal}; then
			eaclocal
			_at_trace_data=$(_autotools_trace)
			_autotools_prepare_dirs
		fi

		if [[ -z ${AT_NO_RECURSIVE} ]]; then
			local x dirs
			local -a subdirs
			dirs=$(autotools_check_macro_val AC_CONFIG_SUBDIRS)
			_autotools_split_words subdirs "${dirs}"
			for x in "${subdirs[@]}"; do
				[[ -f ${x}/configure.ac || -f ${x}/configure.in ]] || continue
				(cd -- "${x}" && AT_NOELIBTOOLIZE=yes eautoreconf) ||
					die "Failed regenerating subdirectory '${x}'"
			done
		fi

		eautoconf --force

		[[ ${AT_NOEAUTOHEADER} != "yes" ]] && eautoheader --force
		if [[ ${AT_NOEAUTOMAKE} != "yes" ]]; then
			FROM_EAUTORECONF="yes" eautomake ${AM_OPTS}
			# Automake --force-missing can replace the copies from eautoconf.
			_autotools_install_config_helpers
		fi
		[[ ${AT_NOELIBTOOLIZE} != "yes" ]] && elibtoolize --force "${PWD}"

		return 0
	}

	_autotools_prepare_dirs() {
		local aux dir dirs
		local -a macro_dirs

		aux=$(autotools_check_macro_val AC_CONFIG_AUX_DIR)
		# Autoconf searches declared auxiliary directories in order.
		aux=${aux%%$'\n'*}
		[[ -z ${aux} ]] || mkdir -p -- "${aux}" || die
		dirs=$(autotools_check_macro_val AC_CONFIG_MACRO_DIR_TRACE AC_CONFIG_MACRO_DIRS AC_CONFIG_MACRO_DIR)
		_autotools_split_words macro_dirs "${dirs}"
		for dir in "${macro_dirs[@]}"; do
			mkdir -p -- "${dir}" || die
		done
	}

	# --- Macro usage probes ---
	_at_uses_pkg() {
		# prefer autoconf tracing, fall back to a light grep on configure
		if [[ -n $(autotools_check_macro "$@") ]]; then
			return 0
		else
			local macro
			local -a args=()
			for macro; do
				args+=( -e "^[[:space:]]*${macro}\>" )
			done
			# tolerate both configure.ac and generated configure
			grep -E -q "${args[@]}" configure.* 2>/dev/null
		fi
	}
	_at_uses_autoheader() {
		if [[ ${_at_trace_dir-} == "${PWD}" ]]; then
			# An inactive m4 branch can mention AC_CONFIG_HEADERS without
			# requesting a header. Use the same trace as autoheader.
			[[ -n $(autotools_check_macro AC_CONFIG_HEADERS) ]]
		else
			_at_uses_pkg A{C,M}_CONFIG_HEADER{S,}
		fi
	}
	_at_uses_automake()    { _at_uses_pkg AM_INIT_AUTOMAKE ; }
	_at_uses_gettext()     { _at_uses_pkg AM_GNU_GETTEXT_{,REQUIRE_}VERSION ; }
	_at_uses_glibgettext() { _at_uses_pkg AM_GLIB_GNU_GETTEXT ; }
	_at_uses_intltool()    { _at_uses_pkg {AC,IT}_PROG_INTLTOOL ; }
	_at_uses_gtkdoc()      { _at_uses_pkg GTK_DOC_CHECK ; }
	_at_uses_gnomedoc()    { _at_uses_pkg GNOME_DOC_INIT ; }
	_at_uses_libtool()     { _at_uses_pkg A{C,M}_PROG_LIBTOOL LT_INIT ; }
	_at_uses_libltdl()     { _at_uses_pkg LT_CONFIG_LTDL_DIR ; }

	# --- eaclocal and helpers ---
	# Read only include options from upstream Makefiles. Do not evaluate
	# Make or shell code, and pass paths as individual arguments.
	eaclocal_amflags() {
		local -n _amflags=$1
		local value= file word= quote= ch dir name
		local -a words=()
		local i
		_amflags=()
		for file in GNUmakefile.am Makefile.am gnumakefile.am GNUmakefile.in Makefile.in gnumakefile.in; do
			[[ -f ${file} ]] || continue
			value=$(awk '/^[[:blank:]]*ACLOCAL_AMFLAGS[[:blank:]]*[:?]?=/ {
				sub(/^[^=]*=/, "")
				printf " "
				while (/\\$/) {
					sub(/\\$/, "")
					printf "%s ", $0
					if (getline <= 0) exit
				}
				print
				exit
			}' "${file}") || die "Unable to read ACLOCAL_AMFLAGS in ${file}"
			[[ -z ${value} ]] || break
		done

		for (( i = 0; i < ${#value}; i++ )); do
			ch=${value:i:1}
			if [[ ${ch} == '\' && ${quote} != "'" ]]; then
				i=$(( i + 1 ))
				(( i < ${#value} )) || die "Trailing escape in ACLOCAL_AMFLAGS in ${file}"
				word+=${value:i:1}
			elif [[ -n ${quote} ]]; then
				if [[ ${ch} == "${quote}" ]]; then
					quote=
				else
					word+=${ch}
				fi
			else
				case ${ch} in
					"'"|'"') quote=${ch} ;;
					'#') break ;;
					[[:space:]])
						[[ -z ${word} ]] || words+=( "${word}" )
						word=
						;;
					*) word+=${ch} ;;
				esac
			fi
		done
		[[ -z ${quote} ]] || die "Unterminated quote in ACLOCAL_AMFLAGS in ${file}"
		[[ -z ${word} ]] || words+=( "${word}" )
		for (( i = 0; i < ${#words[@]}; i++ )); do
			case ${words[i]} in
				# Make-time user flags are not bootstrap include paths.
				'${ACLOCAL_FLAGS}'|'$(ACLOCAL_FLAGS)') continue ;;
				-I) i=$(( i + 1 )); dir=${words[i]-} ;;
				-I?*) dir=${words[i]#-I} ;;
				*) die "Expected -I in ACLOCAL_AMFLAGS in ${file}: ${words[i]}" ;;
			esac
			# Regeneration runs in the source directory, not a VPATH build.
			for name in srcdir top_srcdir builddir top_builddir; do
				dir=${dir//\$(${name})/.}
				dir=${dir//\$\{${name}\}/.}
			done
			[[ -n ${dir} && ${dir} != *[\$\`]* ]] ||
				die "Invalid include directory in ACLOCAL_AMFLAGS in ${file}: ${dir}"
			_amflags+=( -I "${dir}" )
		done
	}

	eaclocal() {
		if [[ ! -f "${T}/aclocal/dirlist" ]]; then
			mkdir -p "${T}/aclocal" || die
			cat <<- EOF > "${T}/aclocal/dirlist" || die
				${BROOT}/usr/share/aclocal
				${ESYSROOT}/usr/share/aclocal
			EOF
		fi

		# only run when aclocal.m4 is missing or was generated by aclocal
		if [[ ! -f aclocal.m4 || -n $(grep -e 'generated.*by aclocal' aclocal.m4 2>/dev/null) ]]; then
			local -a amflags
			eaclocal_amflags amflags
			autotools_run_tool --at-m4flags aclocal \
				"$@" \
				"${amflags[@]}" \
				--system-acdir="${T}/aclocal"
		fi
	}

	# --- Helper for libtoolize ---
	_elibtoolize() {
		local LIBTOOLIZE
		if command -v glibtoolize >/dev/null 2>&1; then
			LIBTOOLIZE=glibtoolize
		else
			LIBTOOLIZE=libtoolize
		fi

		if [[ ${1-} == "--auto-ltdl" ]]; then
			shift
			_at_uses_libltdl && set -- "$@" --ltdl
		fi

		[[ -f GNUmakefile.am || -f Makefile.am ]] && set -- "$@" --automake

		autotools_run_tool "${LIBTOOLIZE}" "$@"
	}

	# --- Core tool runners ---
	eautoheader() {
		_at_uses_autoheader || return 0
		autotools_run_tool --at-m4flags autoheader "$@"
	}

	_autotools_install_config_helpers() {
		local aux _gnuconfig
		aux=$(autotools_check_macro_val AC_CONFIG_AUX_DIR)
		aux=${aux%%$'\n'*}
		aux=${aux:-.}
		_gnuconfig=$(gnuconfig_findnewest) || die "No usable GNU config files"
		mkdir -p -- "${aux}" || die
		cp --remove-destination -- "${_gnuconfig}/config.guess" "${_gnuconfig}/config.sub" "${aux}/" || die
	}

	eautoconf() {
		if [[ ! -f configure.ac && ! -f configure.in ]]; then
			eerror "No configure.{ac,in} present in '${PWD}'"
			die "No configure.{ac,in} present"
		fi

		# normalize to configure.ac if needed
		if [[ ! -e configure.ac && -e configure.in ]]; then
			mv configure.{in,ac} || die
		fi

		_autotools_install_config_helpers

		autotools_run_tool --at-m4flags autoconf "$@"
	}

	eautomake() {
		local -a extra_opts=()
		local makefile_name=

		# find a toplevel makefile template if present
		local cand
		for cand in GNUmakefile.am Makefile.am gnumakefile.am; do
			if [[ -f ${cand} ]]; then
				makefile_name=${cand}
				break
			fi
		done

		# trigger only if automake is in use when no makefile is present
		if [[ -z ${makefile_name} ]]; then
			_at_uses_automake || return 0
		elif [[ -z ${FROM_EAUTORECONF} && -f ${makefile_name%.am}.in ]]; then
			# avoid stale .in by a full eautoreconf
			eautoreconf
		fi

		# add --foreign when GNU files are missing
		[[ -f INSTALL && -f AUTHORS && -f ChangeLog && -f NEWS && -f README ]] || extra_opts+=( --foreign )

		# add --force-missing for modern automake
		local _amv
		_amv=$(autotools_run_tool --at-output automake --version 2>/dev/null | sed -n -e '1{s:.*(GNU automake) ::p;q}')
		case ${_amv} in
			1.4|1.4[.-]*) ;;
			*) extra_opts+=( --force-missing ) ;;
		esac

		autotools_run_tool automake --add-missing --copy "${extra_opts[@]}" "$@"
	}

	eautopoint() {
		autotools_run_tool autopoint "$@"
	}

	config_rpath_update() {
		local src="${BROOT}/usr/share/gettext/config.rpath"
		[[ $# -eq 0 ]] && mapfile -t _found < <(find -name config.rpath) || true
		if [[ $# -eq 0 ]]; then
			set -- "${_found[@]}"
		fi
		[[ $# -eq 0 ]] && return 0
		einfo "Updating all config.rpath files"
		local dst
		for dst in "$@"; do
			einfo "   ${dst}"
			cp "${src}" "${dst}" || die
		done
	}

	# --- Core autotools runner with logging ---
	autotools_run_tool() {
		local autofail=true m4flags=false missing_ok=false return_output=false
		while [[ $# -gt 0 ]]; do
			case $1 in
				--at-no-fail) autofail=false ;;
				--at-m4flags) m4flags=true ;;
				--at-missing) missing_ok=true ;;
				--at-output)  return_output=true ;;
				*) break ;;
			esac
			shift
		done

		if [[ ${EBUILD_PHASE_FUNC} != "src_prepare" ]]; then
			eqawarn "Running '$1' in ${EBUILD_PHASE_FUNC} phase"
		fi

		if ${missing_ok} && ! command -v "$1" >/dev/null 2>&1; then
			einfo "Skipping '$*' because '$1' not installed"
			return 0
		fi

		local STDERR_TARGET="${T}/${1##*/}.out"
		if [[ -e ${STDERR_TARGET} ]]; then
			local i=1
			while :; do
				STDERR_TARGET="${T}/${1##*/}-${i}.out"
				[[ -e ${STDERR_TARGET} ]] || break
				: $(( i++ ))
			done
		fi

		if ${m4flags}; then
			local -a includes
			_autotools_include_flags includes
			set -- "$1" "${includes[@]}" "${@:2}"
		fi

		if ${return_output}; then
			"$@"
			return
		fi

		printf '***** %s *****\n***** PWD: %s\n***** %s\n\n' "$1" "${PWD}" "$*" > "${STDERR_TARGET}" ||
			die "Unable to write '${STDERR_TARGET}'"

		ebegin "Running '$*'"
		"$@" >> "${STDERR_TARGET}" 2>&1
		local rc=$?
		if ! eend ${rc} && ${autofail}; then
			eerror "Failed running '$1'"
			eerror "Include in your bug report the contents of:"
			eerror "  ${STDERR_TARGET}"
			die "Failed running '$1'"
		fi
	}

	# --- autoconf tracing helpers ---
	ALL_AUTOTOOLS_MACROS=(
		A{C,M}_PROG_LIBTOOL LT_INIT LT_CONFIG_LTDL_DIR
		A{C,M}_CONFIG_HEADER{S,}
		AC_CONFIG_SUBDIRS
		AC_CONFIG_AUX_DIR AC_CONFIG_MACRO_DIR AC_CONFIG_MACRO_DIRS AC_CONFIG_MACRO_DIR_TRACE
		AM_INIT_AUTOMAKE
		AM_GLIB_GNU_GETTEXT
		AM_GNU_GETTEXT_{,REQUIRE_}VERSION
		{AC,IT}_PROG_INTLTOOL
		GTK_DOC_CHECK
		GNOME_DOC_INIT
	)

	_autotools_trace() {
		[[ -f configure.ac || -f configure.in ]] || return 0
		local -a includes
		_autotools_include_flags includes
		# Inputs can come from arbitrary m4_include paths. Let Autoconf
		# re-read them rather than maintaining a partial mtime cache.
		# Bootstrap traces can be incomplete until aclocal has run.
		autoconf --force "${includes[@]}" "${ALL_AUTOTOOLS_MACROS[@]/#/--trace=}" 2>/dev/null || :
	}

	autotools_check_macro() {
		[[ -f configure.ac || -f configure.in ]] || return 0
		local macro data
		local -a args=()
		for macro; do
			has "${macro}" "${ALL_AUTOTOOLS_MACROS[@]}" || die "internal error: add ${macro} to ALL_AUTOTOOLS_MACROS"
			args+=( -e ":${macro}:" )
		done

		if [[ ${_at_trace_dir-} == "${PWD}" ]]; then
			data=${_at_trace_data}
		else
			data=$(_autotools_trace)
		fi
		grep "${args[@]}" <<< "${data}" || true
	}

	autotools_check_macro_val() {
		local macro
		for macro; do
			autotools_check_macro "${macro}" | \
				awk -v marker=":${macro}:" '{ pos = index($0, marker); if (pos) print substr($0, pos + length(marker)) }' | uniq
		done
		return 0
	}

	# --- m4 include flags construction ---
	_autotools_split_words() {
		IFS=$' \t\n' read -r -d '' -a "$1" <<< "$2" || :
	}

	_autotools_include_flags() {
		local -n _includes=$1
		local -a paths
		local var dir
		_includes=()
		# Ebuilds may set arrays to preserve spaces, or whitespace-separated
		# strings. Expand any ebuild variables at assignment time.
		for var in AT_M4DIR AT_SYS_M4DIR; do
			local -n setting=${var}
			if [[ $(declare -p "${var}") == declare\ -a* ]]; then
				paths=( "${setting[@]}" )
			else
				_autotools_split_words paths "${setting}"
			fi
			for dir in "${paths[@]}"; do
				[[ -z ${dir} ]] || _includes+=( -I "${dir}" )
			done
		done
	}

fi
