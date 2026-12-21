<p align="center">
  <img src="assets/images/project-logo.png" alt="Bash Linux Operations Automation" width="100%">
</p>

<h1 align="center">Bash Linux Operations Automation</h1>

<p align="center">
  <b>Automating Linux System Administration, Monitoring and Operational Tasks Using Bash Scripting</b>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-Linux-blue?style=flat-square&logo=linux&logoColor=white">
  <img src="https://img.shields.io/badge/Scripting-Bash-green?style=flat-square&logo=gnubash&logoColor=white">
  <img src="https://img.shields.io/badge/Cloud-AWS-orange?style=flat-square&logo=amazonaws&logoColor=white">
  <img src="https://img.shields.io/badge/Environment-Amazon%20Linux%202023-232F3E?style=flat-square&logo=amazonaws&logoColor=white">
  <img src="https://img.shields.io/badge/Status-In%20Progress-yellow?style=flat-square">
</p>

---

## 1. About the Project

**Bash Linux Operations Automation** is a hands-on project focused on automating routine Linux system administration and operational activities using Bash scripting.

The project aims to build a collection of reusable automation scripts for system monitoring, process management, log analysis, disk management, backup operations and other day-to-day Linux administration tasks.

The scripts are developed and tested in a Linux environment, with practical implementation on AWS EC2 using Amazon Linux 2023.

The goal is to develop practical Linux administration and automation skills through real-world operational scenarios.

## 2. Project Objectives

- Automate repetitive Linux system administration tasks.
- Monitor system resources such as CPU, memory and disk utilization.
- Monitor processes and important system services.
- Automate log monitoring and analysis.
- Identify and manage disk space and storage usage.
- Automate backup and routine maintenance activities.
- Implement scheduled automation using Cron.
- Generate meaningful operational reports.
- Develop reusable, modular and maintainable Bash scripts.
- Gain practical experience with Linux operations on AWS EC2.

## 3. Technology Stack

| Category | Technology |
|---|---|
| Operating System | Amazon Linux 2023 |
| Scripting Language | Bash / Shell Scripting |
| Cloud Platform | Amazon Web Services (AWS) |
| Compute | Amazon EC2 |
| Scheduling | Cron (planned) |
| Version Control | Git |
| Source Code Management | GitHub |
| Utilities | Linux CLI, grep, awk, sed, df |
| Legacy Scripts | Python |

## 4. Repository Structure

```text
Bash-Linux-Operations-Automation/
│
├── assets/
│   └── images/
│       └── project-logo.png
│
├── config/
│   └── monitoring.conf
│
├── scripts/
│   └── health/
│       └── system_health_check.sh
│
├── legacy/
│   └── hortonworks/
│       ├── CleanHDFS.py
│       └── CleanLocal.py
│
└── README.md
```

## 5. Automation Modules

### Module 01 – System Health Monitoring

**Status: Implemented and Tested**

A Bash-based utility that monitors essential Linux system resources and evaluates their health against configurable thresholds.

**Features:**
- CPU utilization monitoring using `/proc/stat`.
- Memory utilization monitoring using `/proc/meminfo`.
- Disk utilization monitoring using `df`.
- Configurable CPU, memory and disk thresholds.
- Individual resource health evaluation.
- Overall system health status.
- Terminal-based monitoring output.

**Configuration:** `config/monitoring.conf`

| Resource | Default Threshold |
|---|---:|
| CPU | 80% |
| Memory | 80% |
| Disk | 80% |

**Execution:**

```bash
./scripts/health/system_health_check.sh
```

**Validation:**
- Bash syntax validation using `bash -n`.
- Healthy scenario tested with 80% thresholds.
- Warning scenario tested with temporary 10% thresholds.
- Original thresholds restored and final execution verified.

## 6. Planned Automation Modules

| Module | Area |
|---|---|
| Module 02 | Process Monitoring and Management |
| Module 03 | Log Monitoring and Analysis |
| Module 04 | Disk and Storage Management |
| Module 05 | Backup and Recovery Automation |
| Module 06 | Service Monitoring |
| Module 07 | Scheduled Operations and Cron Automation |
| Module 08 | Linux Maintenance and Cleanup Utilities |

## 7. Legacy Hortonworks Utilities

The repository retains two previously developed Python utilities:

- `CleanHDFS.py` – HDFS cleanup utility.
- `CleanLocal.py` – Local filesystem cleanup utility.

These are maintained under `legacy/hortonworks/` for reference.

## 8. Development Environment

| Component | Environment |
|---|---|
| Cloud Instance | AWS EC2 |
| Operating System | Amazon Linux 2023 |
| Shell | Bash |
| Version Control | Git |
| Repository Hosting | GitHub |

## 9. Learning Outcomes

- Linux system administration.
- Bash scripting and automation.
- Linux resource monitoring.
- Process and service management.
- Configuration-driven scripting.
- Shell utilities and command-line tools.
- AWS EC2 operations.
- Git and GitHub workflows.

---

**Project Status:** In Progress

Additional automation modules will be implemented, tested and documented incrementally.
