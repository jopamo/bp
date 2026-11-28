# Copyright 1999-2023 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

# @ECLASS: multiprocessing.eclass
# @MAINTAINER:
# base-system@gentoo.org
# @AUTHOR:
# Brian Harring <ferringb@gentoo.org>
# Mike Frysinger <vapier@gentoo.org>
# @SUPPORTED_EAPIS: 5 6 7 8
# @BLURB: multiprocessing helper functions
# @DESCRIPTION:
# The multiprocessing eclass contains a suite of utility functions
# that could be helpful to controlling parallel multiple job execution.
# The most common use is processing MAKEOPTS in order to obtain job
# count.
#
# @EXAMPLE:
#
# @CODE
# src_compile() {
#   # custom build system that does not support most of MAKEOPTS
#   ./mybs -j$(makeopts_jobs)
# }
# @CODE

if [[ -z ${_MULTIPROCESSING_ECLASS:-} ]]; then
_MULTIPROCESSING_ECLASS=1

# @FUNCTION: get_nproc
# @USAGE: [${fallback:-1}]
# @DESCRIPTION:
# Attempt to figure out the number of processing units available.
# If the value can not be determined, prints the provided fallback
# instead. If no fallback is provided, defaults to 1.
get_nproc() {
	local nproc=""

	# GNU
	if type -P nproc &>/dev/null; then
		nproc=$(nproc) || nproc=
	fi

	# BSD
	if [[ -z ${nproc} ]] && type -P sysctl &>/dev/null; then
		nproc=$(sysctl -n hw.ncpu 2>/dev/null) || nproc=
	fi

	# fallback to python2.6+
	# note: this may fail (raise NotImplementedError)
	if [[ -z ${nproc} ]] && type -P python &>/dev/null; then
		nproc=$(python -c 'import multiprocessing; print(multiprocessing.cpu_count());' 2>/dev/null) || nproc=
	fi

	if [[ -n ${nproc} ]]; then
		echo "${nproc}"
	else
		echo "${1:-1}"
	fi
}

# @FUNCTION: _get_all_makeopts
# @INTERNAL
# @DESCRIPTION:
# Returns ${MAKEOPTS} ${GNUMAKEFLAGS} ${MAKEFLAGS}.
_get_all_makeopts() {
	printf '%s %s %s\n' "${MAKEOPTS-}" "${GNUMAKEFLAGS-}" "${MAKEFLAGS-}"
}

_makeopts_last_value() {
	local opts=$1 attached=$2 bare=$3 number=$4 token value=
	local -a args=()
	local i found=0

	IFS=$' \t\n' read -r -d '' -a args <<< "${opts}" || :
	for (( i=0; i<${#args[@]}; ++i )); do
		token=${args[i]}
		[[ ${token} != -- ]] || break
		if [[ ${token} =~ ^${attached}(${number})$ ]]; then
			found=1
			value=${BASH_REMATCH[2]}
		elif [[ ${token} =~ ^${bare}$ ]]; then
			found=1
			value=
			if [[ ${args[i+1]-} =~ ^${number}$ ]]; then
				value=${args[i+1]}
				(( ++i ))
			fi
		fi
	done

	(( found )) || return 1
	printf '%s\n' "${value}"
}

# @FUNCTION: get_makeopts_jobs
# @USAGE: [jobs-for-bare-option]
# @DESCRIPTION:
# Return the number of jobs extracted from the make options (MAKEOPTS,
# GNUMAKEFLAGS, MAKEFLAGS). Use the supplied value for a bare jobs option,
# and 1 when no jobs option is present.
get_makeopts_jobs() {
	makeopts_jobs "$(_get_all_makeopts)" "${1:-1}"
}

# @FUNCTION: makeopts_jobs
# @USAGE: [${MAKEOPTS}] [${inf:-$(( $(get_nproc) + 1 ))}]
# @DESCRIPTION:
# Searches the arguments (or sensible defaults) and extracts the jobs number
# specified therein.  Useful for running non-make tools in parallel too.
# i.e. if the user has MAKEOPTS=-j9, this will echo "9" -- we can't return the
# number as bash normalizes it to [0, 255].  If the flags haven't specified a
# -j flag, then "1" is shown as that is the default `make` uses.  If the flags
# specify -j without a number, ${inf} is returned (defaults to nproc).
makeopts_jobs() {
	[[ $# -eq 0 ]] && set -- "$(_get_all_makeopts)"
	local jobs
	if jobs=$(_makeopts_last_value "$1" '(-[a-z]*j|--jobs=)' '(-[a-z]*j|--jobs)' '[0-9]+'); then
		printf '%s\n' "${jobs:-${2:-$(( $(get_nproc) + 1 ))}}"
	else
		printf '1\n'
	fi
}

# @FUNCTION: get_makeopts_loadavg
# @USAGE: [default-loadavg]
# @DESCRIPTION:
# Return the value for the load-average extracted from the make options (MAKEOPTS,
# GNUMAKEFLAGS, MAKEFLAGS).  If the make options do not specify a value, then
# either the optional provided default is returned, or 999.
get_makeopts_loadavg() {
	makeopts_loadavg "$(_get_all_makeopts)" "${1:-999}"
}

# @FUNCTION: makeopts_loadavg
# @USAGE: [${MAKEOPTS}] [${inf:-999}]
# @DESCRIPTION:
# Searches the arguments (or sensible defaults) and extracts the value set
# for load-average. For make and ninja based builds this will mean new jobs are
# not only limited by the jobs-value, but also by the current load - which might
# get excessive due to I/O and not just due to CPU load.
# Be aware that the returned number might be a floating-point number. Test
# whether your software supports that.
# If no limit is specified or --load-average is used without a number, ${inf}
# (defaults to 999) is returned.
makeopts_loadavg() {
	[[ $# -eq 0 ]] && set -- "$(_get_all_makeopts)"
	local lavg
	lavg=$(_makeopts_last_value "$1" '(-[a-z]*l|--load-average=|--max-load=)' '(-[a-z]*l|--load-average|--max-load)' \
		'([0-9]+(\.[0-9]*)?|\.[0-9]+)') || lavg=
	printf '%s\n' "${lavg:-${2:-999}}"
}

fi
