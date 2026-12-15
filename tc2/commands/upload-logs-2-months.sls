upload_logs_2_months:
  cmd.run:
    - name: |
        log_file="/tmp/journalctl-logs-last-2-months.log"
        journalctl --since "2 months ago" -r -n 20000 | gzip > "$log_file.gz"
        salt-call cp.push "$log_file.gz"
    - shell: /bin/bash
