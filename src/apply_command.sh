local -a tfvars_opts=()
tfvars_opts+=("${args[--destroy]}")
tfvars_opts+=("${args[--refresh-only]}")
tfvars_opts+=("${args[--auto-approve]}")

if [[ ( -n "${args[--plan-all]}" || -n "${args[--all]}" ) && -n "${args[file]}" ]]; then
  echo "Error: cannot use --plan-all or --all together with FILE." >&2
  return 1
fi

if [[ -n "${args[--plan-all]}" ]] ; then

  local exit_code f ws
  local has_error=0
  local had_nullglob=0
  local -a files=()
  local -A results=()

  shopt -q nullglob && had_nullglob=1
  shopt -s nullglob
  files=(plans/*.tfplan)
  (( had_nullglob )) || shopt -u nullglob

  if (( ${#files[@]} == 0 )); then
    echo "No matching files found: plans/*.tfplan" >&2
    return 1
  fi

  for f in "${files[@]}" ; do
    ws="$(basename "$f" ".tfplan")"
    # check corresponding tfvars exists.
    if [[ ! -f "envs/$ws.tfvars" ]] ; then
      results["$f"]="skipped (missing envs/$ws.tfvars)"
      continue
    fi

    echo "==> $f"
    set +e
    apply_tfplan "$f"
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

elif [[ -n "${args[--all]}" ]]; then

  local exit_code f
  local has_error=0
  local had_nullglob=0
  local -a files=()
  local -A results=()

  shopt -q nullglob && had_nullglob=1
  shopt -s nullglob
  files=(envs/*.tfvars)
  (( had_nullglob )) || shopt -u nullglob

  if (( ${#files[@]} == 0 )); then
    echo "No matching files found: envs/*.tfvars" >&2
    return 1
  fi

  for f in "${files[@]}" ; do
    echo "==> $f"
    set +e
    apply_tfvars "$f" "${tfvars_opts[@]}"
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

elif [[ -n "${args[file]}" ]]; then

  case "${args[file]}" in
    envs/*)  apply_tfvars "${args[file]}" "${tfvars_opts[@]}";;
    plans/*) apply_tfplan "${args[file]}" ;;
  esac

else
  echo "Error: specify FILE, --all, or --plan-all." >&2
  return 1
fi

