local -a push_opts=()
push_opts+=("${args[--force]}")
push_opts+=("${args[--ignore-remote-version]}")

if [[ -n "${args[--all]}" && -n "${args[file]}" ]]; then
  echo "Error: cannot use --all together with FILE." >&2
  return 1
fi

if [[ -n "${args[--all]}" ]]; then
  local exit_code f ws
  local has_error=0
  local had_nullglob=0
  local -a files=()
  local -A results=()

  shopt -q nullglob && had_nullglob=1
  shopt -s nullglob
  files=(migrates/*.tfstate)
  (( had_nullglob )) || shopt -u nullglob

  if (( ${#files[@]} == 0 )); then
    echo "No matching files found: migrates/*.tfstate" >&2
    return 1
  fi

  for f in "${files[@]}" ; do
    ws="$(basename "$f" ".tfstate")"
    # check corresponding tfvars exists.
    if [[ ! -f "envs/$ws.tfvars" ]] ; then
      results["$f"]="skipped (missing envs/$ws.tfvars)"
      continue
    fi

    echo "==> $f"
    set +e
    push_tfstate "$f" "${push_opts[@]}"
    exit_code="$?"
    set -e

    case "$exit_code" in
      0) results["$f"]="ok" ;;
      1) results["$f"]="error"; has_error=1 ;;
      *) results["$f"]="unexpected exit code ($exit_code)"; has_error=1 ;;
    esac
  done

  print_results_summary results
  (( has_error == 0 )) || return 1
elif [[ -n "${args[file]}" ]] ; then
  push_tfstate "${args[file]}" "${push_opts[@]}"
else
  echo "Error: specify FILE or --all." >&2
  return 1
fi

