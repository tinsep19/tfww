if [[ -n "${args[--all]}" && -n "${args[file]}" ]]; then
  echo "Error: cannot use --all together with FILE." >&2
  return 1
fi

if [[ -n "${args[--all]}" ]]; then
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
    plan_tfvars "$f" "${args[--destroy]}" "${args[--refresh-only]}"
    exit_code="$?"
    set -e
    case "$exit_code" in
      0) results["$f"]="no changes" ;;
      1) results["$f"]="error"; has_error=1 ;;
      2) results["$f"]="changes" ;;
      *) results["$f"]="unexpected exit code ($exit_code)"; has_error=1 ;;
    esac
  done

  print_results_summary results
  (( has_error == 0 )) || return 1
elif [[ -n "${args[file]}" ]]; then
  plan_tfvars "${args[file]}" "${args[--destroy]}" "${args[--refresh-only]}"
else
  echo "Error: specify FILE or --all." >&2
  return 1
fi

