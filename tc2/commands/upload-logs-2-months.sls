upload_logs_2_months:
  cmd.run:
    - name: |
        set -o pipefail
        log_file="/tmp/journalctl-logs-last-2-months.log.gz"
        # Only the newest 20,000 lines are uploaded (journalctl -r gives newest first), piped straight into gzip.
        journalctl --since "2 months ago" -r -n 20000 | gzip > "$log_file"
        salt-call cp.push "$log_file"
    - shell: /bin/bash
