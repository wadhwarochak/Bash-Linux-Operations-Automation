# Hortonworks Administration Scripts

This module contains two existing Python automation scripts developed for housekeeping and log cleanup operations in Hortonworks Data Platform (HDP).

## Scripts

| Script | Description | Execution User |
|---|---|---|
| CleanLocal.py | Cleans old logs and unnecessary files from local HDP node directories. | root |
| CleanHDFS.py | Cleans old application logs, Hive LLAP packages and Ranger audit files from HDFS. | hdfs |

## Requirements

- Python runtime
- Hortonworks / HDP environment
- Appropriate Linux or HDFS permissions
- Hadoop CLI for CleanHDFS.py
- python-dateutil for CleanHDFS.py

## Execution

Local filesystem cleanup:

    sudo python CleanLocal.py

HDFS cleanup:

    sudo -u hdfs python CleanHDFS.py

## Important Notes

- Both scripts perform destructive deletion operations.
- CleanLocal.py requires root privileges.
- CleanHDFS.py requires an operational Hadoop/HDFS environment.
- Review cleanup paths and retention rules before execution.
- CleanHDFS.py requires syntax validation before execution.

No Hortonworks cluster deployment is included in this repository.

For detailed functionality, dependencies and operational considerations, refer to:

documentation/hortonworks_scripts.md
