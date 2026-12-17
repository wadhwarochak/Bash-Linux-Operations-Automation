<p align="center">
  <img src="assets/images/project-logo.png"
       alt="Bash Linux Operations Automation"
       width="100%">
</p>

<h1 align="center">Bash Linux Operations Automation</h1>

<p align="center">
  Linux System Administration | Bash Scripting | AWS EC2 | Operations Automation
</p>

---

## 1. About the Project

This project focuses on automating common Linux system administration and operational tasks using Bash scripting.

The implementation is performed on an Amazon Linux 2023 EC2 instance, with an emphasis on practical Linux operations, monitoring, automation, and scripting.

## 2. Project Objectives

- Automate routine Linux administration tasks.
- Monitor system health and resource utilization.
- Monitor running processes and system services.
- Analyze and manage system logs.
- Automate disk cleanup and backup activities.
- Schedule recurring tasks using Cron.
- Develop reusable Bash scripts with logging and configuration.

## 3. Technology Stack

| Technology | Purpose |
|---|---|
| Amazon Linux 2023 | Operating system |
| AWS EC2 | Cloud infrastructure |
| Bash | Automation scripting |
| Git & GitHub | Version control |
| Cron | Scheduled execution |
| Linux utilities | System monitoring and administration |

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
├── documentation/
│   └── hortonworks_scripts.md
│
├── logs/
│
├── reports/
│
├── scripts/
│   ├── health/
│   │   └── system_health_check.sh
│   │
│   └── hortonworks/
│       ├── CleanLocal.py
│       ├── CleanHDFS.py
│       └── README.md
│
├── .gitignore
└── README.md
```

## 5. Implemented Modules

### Module 1: Linux System Health Monitoring

**Status: Completed**

Automated monitoring of the EC2 instance's system resources.

**Features**

- CPU utilization monitoring.
- Memory utilization monitoring.
- Root disk utilization monitoring.
- Configurable warning and critical thresholds.
- Overall system health status.
- Timestamped monitoring reports.
- Historical monitoring logs.
- Automated execution using Cron.

**Monitoring Thresholds**

| Resource | Warning | Critical |
|---|---:|---:|
| CPU | 70% | 90% |
| Memory | 70% | 90% |
| Disk | 75% | 90% |

Thresholds are maintained in `config/monitoring.conf`.

**Execute the script**

```bash
./scripts/health/system_health_check.sh
```

**Automated Scheduling**

The script is scheduled to execute every five minutes using Cron.

```cron
*/5 * * * * /home/ec2-user/Bash-Linux-Operations-Automation/scripts/health/system_health_check.sh
```

**Generated Outputs**

- `logs/system_health.log` – Historical monitoring summary.
- `reports/` – Timestamped system health reports.

### Module 2: Hortonworks Cleanup Scripts

**Status: Existing Scripts Included**

This module contains two Python scripts previously developed for Hortonworks environment maintenance.

| Script | Purpose |
|---|---|
| CleanLocal.py | Cleanup of old local Hadoop ecosystem logs |
| CleanHDFS.py | Cleanup of selected HDFS application and audit data |

These scripts are retained as part of the project.

**Important:** These scripts perform destructive cleanup operations and require the appropriate Hortonworks environment, permissions, and dependencies. They have not been executed on the current EC2 instance.

## 6. Project Roadmap

| Module | Description | Status |
|---|---|---|
| 1 | Linux System Health Monitoring | Completed |
| 2 | Hortonworks Cleanup Scripts | Included |
| 3 | Process Monitoring Automation | Planned |
| 4 | Log Monitoring Automation | Planned |
| 5 | Disk Cleanup Automation | Planned |
| 6 | Backup Automation | Planned |
| 7 | Application Monitoring | Planned |
| 8 | Advanced Scheduling and Reporting | Planned |

## 7. Learning Outcomes

Through this project, the following practical skills are developed:

- Linux command-line operations.
- Bash scripting and automation.
- CPU, memory, and disk monitoring.
- Linux process and service management.
- Cron-based task scheduling.
- Log management and reporting.
- AWS EC2 administration.
- Git-based version control.

## 8. Project Information

**Repository:** Bash-Linux-Operations-Automation

**Platform:** AWS EC2 – Amazon Linux 2023

**Language:** Bash and Python

**GitHub:** https://github.com/wadhwarochak/Bash-Linux-Operations-Automation

---

<p align="center">
  Built to practice Linux operations and real-world automation.
</p>
