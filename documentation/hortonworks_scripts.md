# Hortonworks / HDP Log Cleanup Scripts

## 1. Overview

This module contains two Python automation scripts developed to perform log and file cleanup operations in a Hortonworks Data Platform (HDP) environment.

The scripts automate housekeeping activities across local Linux filesystems and Hadoop Distributed File System (HDFS).

### Scripts Included

| Script | Purpose | Execution User |
|---|---|---|
| CleanLocal.py | Clean old logs and unnecessary files from local HDP node directories | root |
| CleanHDFS.py | Clean old logs and unnecessary files stored in HDFS | hdfs |

**Note:** These scripts are included as existing Hortonworks administration utilities. This project does not require deployment or execution of a Hortonworks cluster.

---

## 2. CleanLocal.py – Local Filesystem Cleanup

### Purpose

Automates the cleanup of old log files and unnecessary files from local filesystem directories on an HDP node.

### Key Functionalities

**A. Rotated Log Cleanup**

Identifies and removes rotated log files matching patterns such as:

- `.out.1`
- `.log.7`
- `.err.2`

**B. Old Log Cleanup**

Identifies log files matching configured filename patterns and removes files that have not been accessed for more than 50 days.

**C. Service-Specific Cleanup**

The script checks directories associated with:

- Ambari Agent
- Ambari Server
- Ambari Metrics
- Hadoop HDFS
- Hadoop YARN
- Hadoop MapReduce
- HBase
- Hive
- Atlas
- ZooKeeper
- Spark
- Kafka
- Ranger
- NiFi

**D. Additional Log Cleanup**

Contains explicit cleanup operations for selected Hive, Kafka and NiFi log files.

### Important Functions

| Function | Responsibility |
|---|---|
| deleteLogOutDotNumber() | Identifies rotated `.out`, `.log` and `.err` files |
| deleteDaysOldLogsWithPattern() | Defines cleanup patterns and retention period |
| deleteDaysOldDefinition() | Checks file access age and deletes matching old logs |
| deleteMoreLogs() | Performs additional service-specific cleanup |

### Execution Requirements

- Linux-based HDP node
- Python runtime
- Root user privileges
- Access to configured log directories

### Execution Command

```bash
sudo python CleanLocal.py
```

---

## 3. CleanHDFS.py – HDFS Cleanup

### Purpose

Automates the removal of old application logs, Hive LLAP packages and Ranger audit files from HDFS.

### Key Functionalities

**A. YARN Application Log Cleanup**

- Checks the `/app-logs/` directory.
- Lists application log locations.
- Removes matching application log files recursively.

**B. Hive LLAP Package Cleanup**

- Checks `/user/hive/.yarn/package/LLAP/`.
- Calculates a date approximately three months in the past.
- Identifies older `.tar.gz` files.
- Removes matching outdated packages.

**C. Ranger Audit Cleanup**

Cleans older audit directories from:

- `/ranger/audit/hdfs/`
- `/ranger/audit/hiveServer2/`

The script targets directories corresponding to months approximately three to nine months in the past.

### Important Functions

| Function | Responsibility |
|---|---|
| clearAppLogs() | Removes application logs from HDFS |
| remove_old_files_hive_llap_tar_gz() | Cleans old Hive LLAP packages |
| PurgeRanger() | Removes older Ranger audit directories |

### Execution Requirements

- Hortonworks / HDP environment
- Hadoop and HDFS command-line utilities
- Python runtime
- `python-dateutil` dependency
- HDFS user privileges
- Appropriate HDFS permissions

### Execution Command

```bash
sudo -u hdfs python CleanHDFS.py
```

---

## 4. Dependencies and Environment

| Dependency | CleanLocal.py | CleanHDFS.py |
|---|---|---|
| Python | Required | Required |
| Linux filesystem | Required | Required |
| Hadoop CLI | Not required | Required |
| HDFS access | Not required | Required |
| Root privileges | Required | Not required |
| HDFS user | Not required | Required |
| python-dateutil | Not required | Required |

---

## 5. Operational Considerations

Both scripts perform destructive cleanup operations.

Important considerations:

1. Execute only in the intended HDP environment.
2. Verify configured directories before execution.
3. Review file retention requirements.
4. Ensure required permissions are available.
5. Maintain appropriate backups where necessary.
6. Review deletion commands before production execution.

**Important:** CleanLocal.py uses file access time for its 50-day retention checks, rather than modification time.

CleanHDFS.py uses `-skipTrash`, which bypasses the HDFS trash mechanism. Deleted files may therefore not be recoverable through normal HDFS trash restoration.

---

## 6. Known Limitations

- Log directories and cleanup patterns are hardcoded.
- Retention periods are defined within the scripts.
- Cleanup operations do not provide a configurable dry-run mode.
- The scripts do not generate centralized monitoring reports.
- CleanHDFS.py depends on an operational Hadoop/HDFS environment.
- CleanHDFS.py requires Python indentation and syntax validation before execution.

---

## 7. Project Integration

These scripts are maintained under:

```text
scripts/
└── hortonworks/
    ├── CleanLocal.py
    └── CleanHDFS.py
```

They are retained as existing administration utilities and documented for reference.

No Hortonworks cluster installation, provisioning or deployment is included in this project.

---

## 8. Future Enhancement Opportunities

Potential improvements, if required:

- Configurable cleanup retention periods.
- Dry-run mode.
- Centralized execution logs.
- Cleanup summary reports.
- Better exception handling.
- Safer file deletion mechanisms.
- Command-line arguments for cleanup configuration.
- Automated testing using temporary directories and mocked HDFS commands.
