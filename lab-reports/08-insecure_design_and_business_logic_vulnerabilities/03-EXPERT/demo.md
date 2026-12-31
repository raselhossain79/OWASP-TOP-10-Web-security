# Information Security Analyst — Complete Study Guide

**Target Role:** Assistant Information Security Analyst  
**Organization:** IDLC Finance PLC  
**Assessment Duration:** 70 Minutes  
**Focus Areas:** Network Security, System Security, VAPT, SOC, SIEM, Incident Response, IAM, Vulnerability Management, Cryptography, Risk Management and ISO 27001.

---

## Table of Contents

1. Information Security Fundamentals
2. Network Security
3. System Security and Hardening
4. VAPT and Web Application Security
5. SOC, SIEM and Security Monitoring
6. Incident Response
7. Vulnerability Management
8. Identity and Access Management (IAM)
9. Cryptography
10. Risk Management and ISO 27001
11. Business Continuity and Disaster Recovery
12. Cyber Threats, Malware and Security Awareness
13. Practical Security Scenarios
14. Quick Revision Sheet

---

# 1. Information Security Fundamentals

## 1.1 CIA Triad

The CIA Triad represents three fundamental principles of information security.

- **Confidentiality:** Ensures information is accessible only to authorized individuals.
  - Examples: Encryption, access control, MFA.
- **Integrity:** Ensures information remains accurate and is not modified without authorization.
  - Examples: Hashing, digital signatures.
- **Availability:** Ensures information and systems remain accessible when required.
  - Examples: Backups, redundancy, DDoS protection.

### Examples

| Situation | Security Principle |
|---|---|
| Customer information exposed | Confidentiality |
| Unauthorized modification of financial records | Integrity |
| Banking application becomes unavailable | Availability |

## 1.2 Important Security Terminology

- **Asset:** Anything valuable to an organization.
- **Threat:** A potential cause of harm.
- **Vulnerability:** A weakness that can be exploited.
- **Exploit:** A technique or code used to abuse a vulnerability.
- **Risk:** Potential loss resulting from a threat exploiting a vulnerability.
- **Impact:** The consequence of a security incident.
- **Mitigation:** Actions taken to reduce risk or impact.
- **Security Control:** A safeguard designed to reduce security risks.

Example:

A banking server contains an unpatched vulnerability.

- Asset: Banking server.
- Threat: Attacker.
- Vulnerability: Unpatched software.
- Exploit: Attacker abuses the weakness.
- Impact: Unauthorized access or data theft.
- Mitigation: Security patching, network controls and monitoring.

## 1.3 Security Controls

### Based on Function

- **Preventive:** Prevents incidents. Example: Firewall, MFA.
- **Detective:** Detects suspicious activities. Example: IDS, SIEM.
- **Corrective:** Helps correct or recover from incidents. Example: Patching, backup restoration.

### Based on Implementation

- Administrative: Policies, procedures, employee training.
- Technical: Firewall, encryption, antivirus.
- Physical: CCTV, access cards, physical locks.

## 1.4 Authentication vs Authorization

- **Authentication:** Verifies who a user is.
- **Authorization:** Determines what a user can access or perform.

Authentication factors:

1. Something you know — Password.
2. Something you have — Security token.
3. Something you are — Fingerprint.

Important concepts:

- **MFA:** Uses two or more different authentication factors.
- **RBAC:** Access permissions based on user roles.
- **ABAC:** Access decisions based on attributes and policies.
- **Least Privilege:** Users receive only the permissions necessary for their duties.
- **Separation of Duties:** Critical responsibilities are divided among multiple individuals.

---

# 2. Network Security

## 2.1 OSI Model

| Layer | Name | Examples |
|---|---|---|
| 7 | Application | HTTP, DNS, SMTP |
| 6 | Presentation | Encryption, encoding |
| 5 | Session | Session management |
| 4 | Transport | TCP, UDP |
| 3 | Network | IP, ICMP, routing |
| 2 | Data Link | MAC, Ethernet, ARP |
| 1 | Physical | Cables, signals, bits |

Important:

- Layer 2: MAC addressing.
- Layer 3: IP addressing.
- Layer 4: TCP/UDP ports.
- Layer 7: Application protocols.

## 2.2 TCP vs UDP

| TCP | UDP |
|---|---|
| Connection-oriented | Connectionless |
| Reliable delivery | No delivery guarantee |
| Uses acknowledgments | No built-in acknowledgment |
| Higher overhead | Lower overhead |
| HTTP/HTTPS, SSH | DNS queries, VoIP |

### TCP Three-Way Handshake

1. SYN
2. SYN-ACK
3. ACK

## 2.3 Common Network Ports

| Protocol | Port | Purpose |
|---|---:|---|
| FTP | 21 | File transfer |
| SSH | 22 | Secure remote access |
| Telnet | 23 | Unencrypted remote access |
| SMTP | 25 | Email transmission |
| DNS | 53 | Domain name resolution |
| DHCP | 67/68 | Automatic IP assignment |
| HTTP | 80 | Web communication |
| POP3 | 110 | Email retrieval |
| NTP | 123 | Time synchronization |
| IMAP | 143 | Email retrieval |
| HTTPS | 443 | Secure web communication |
| SMB | 445 | File sharing |
| RDP | 3389 | Remote desktop |

## 2.4 Network Security Components

- **Firewall:** Controls incoming and outgoing network traffic based on predefined rules.
- **WAF:** Protects web applications by filtering malicious HTTP/HTTPS requests.
- **IDS:** Detects suspicious network activity and generates alerts.
- **IPS:** Detects and can actively block malicious traffic.
- **VPN:** Establishes an encrypted communication tunnel over an untrusted network.
- **NAT:** Translates private and public IP addresses.
- **Proxy:** Acts as an intermediary between a client and a server.
- **Network Segmentation:** Divides a network into isolated zones to reduce unauthorized access and lateral movement.

## 2.5 DNS, DHCP and ARP

- **DNS:** Converts domain names into IP addresses.
- **DHCP:** Automatically assigns IP configuration to network devices.
- **ARP:** Resolves IPv4 addresses to MAC addresses on a local network.

Common attacks:

- DNS Spoofing: Manipulating DNS responses.
- ARP Spoofing: Sending forged ARP messages.
- DHCP Starvation: Exhausting available DHCP leases.
- Rogue DHCP: Unauthorized DHCP servers provide malicious configurations.

## 2.6 Common Network Attacks

- DDoS: Overwhelms a service using traffic from multiple sources.
- MITM: Intercepts communication between two parties.
- DNS Poisoning: Manipulates DNS resolution.
- ARP Spoofing: Manipulates local network address resolution.
- Port Scanning: Identifies exposed network services.
- Packet Sniffing: Captures network traffic.
- VLAN Hopping: Attempts unauthorized access to another VLAN.

---

# 3. System Security and Hardening

## 3.1 Linux Security Commands

| Command | Purpose |
|---|---|
| `whoami` | Displays current user |
| `id` | Displays user and group information |
| `ps aux` | Lists running processes |
| `ss -tulnp` | Displays listening network services |
| `chmod` | Changes file permissions |
| `chown` | Changes file ownership |
| `sudo` | Executes commands with elevated privileges |
| `systemctl` | Manages system services |
| `journalctl` | Reviews system logs |
| `last` | Displays recent login history |
| `find` | Searches for files |

### Linux Permissions

- r = Read
- w = Write
- x = Execute

Example: `chmod 750 file`

- Owner: Read, Write, Execute.
- Group: Read, Execute.
- Others: No permission.

## 3.2 System Hardening

System hardening reduces the attack surface of a system.

Important practices:

1. Disable unnecessary services.
2. Remove unused software.
3. Apply security patches.
4. Enforce strong authentication.
5. Restrict administrator privileges.
6. Enable logging and monitoring.
7. Configure host-based firewalls.
8. Encrypt sensitive data.
9. Secure remote access.
10. Maintain regular backups.

**Attack Surface:** All possible entry points through which an attacker can interact with a system.

## 3.3 Endpoint Security

- **Antivirus:** Detects and removes malware.
- **EDR:** Endpoint Detection and Response; monitors endpoint behavior, detects threats and supports investigation and response.
- **XDR:** Extended Detection and Response; correlates security information across multiple layers such as endpoints, networks and cloud environments.
- **DLP:** Data Loss Prevention; helps prevent unauthorized disclosure of sensitive information.

Important difference:

Traditional antivirus primarily focuses on malware detection, while EDR provides deeper behavioral monitoring, investigation and response capabilities.

---

# 4. VAPT and Web Application Security

## 4.1 Vulnerability Assessment vs Penetration Testing

**Vulnerability Assessment:** Identifies and evaluates security weaknesses.

**Penetration Testing:** Validates whether identified weaknesses can be exploited and assesses their actual impact.

| Vulnerability Assessment | Penetration Testing |
|---|---|
| Identifies weaknesses | Validates exploitability |
| Broad vulnerability coverage | Focuses on exploitation |
| Often scanning-based | Manual and tool-assisted |
| Prioritizes vulnerabilities | Demonstrates potential impact |

### Typical VAPT Lifecycle

1. Scope definition and authorization.
2. Reconnaissance.
3. Scanning and enumeration.
4. Vulnerability identification.
5. Validation and controlled exploitation.
6. Impact assessment.
7. Reporting.
8. Remediation verification.

Always test within the approved scope.

## 4.2 OWASP Top 10 (2021)

| Category | Description |
|---|---|
| A01 Broken Access Control | Unauthorized access to resources |
| A02 Cryptographic Failures | Inadequate protection of sensitive data |
| A03 Injection | Untrusted input interpreted as commands or queries |
| A04 Insecure Design | Missing or weak security design |
| A05 Security Misconfiguration | Insecure system configuration |
| A06 Vulnerable and Outdated Components | Risky or outdated dependencies |
| A07 Identification and Authentication Failures | Weak authentication and identity controls |
| A08 Software and Data Integrity Failures | Untrusted code or data integrity issues |
| A09 Security Logging and Monitoring Failures | Insufficient detection and monitoring |
| A10 Server-Side Request Forgery (SSRF) | Server manipulated into making unintended requests |

## 4.3 Common Web Vulnerabilities

### SQL Injection

Manipulating database queries through unsafe user input.

Potential impact:

- Unauthorized data access.
- Data modification.
- Authentication bypass.

Prevention:

- Parameterized queries.
- Secure ORM usage.
- Least-privilege database accounts.

### Cross-Site Scripting (XSS)

Malicious JavaScript executes in a victim's browser.

Types:

- Reflected XSS.
- Stored XSS.
- DOM-based XSS.

Prevention:

- Context-aware output encoding.
- Safe DOM APIs.
- Input validation.
- Content Security Policy (CSP) as an additional security layer.

### Cross-Site Request Forgery (CSRF)

Tricks an authenticated user's browser into sending an unwanted request to a web application.

Prevention:

- Anti-CSRF tokens.
- SameSite cookies.
- Origin/Referer validation where appropriate.

### Server-Side Request Forgery (SSRF)

Manipulates a server into sending requests to unintended destinations.

Prevention:

- Strict destination allowlisting.
- Network egress restrictions.
- Blocking access to sensitive internal destinations.
- Response validation.

### IDOR / Broken Access Control

Allows a user to access another user's resources by manipulating object identifiers without proper authorization checks.

Prevention:

- Server-side authorization.
- Object-level access checks on every request.
- Least-privilege permissions.

### Authentication Vulnerabilities

Examples:

- Weak passwords.
- Brute-force attacks.
- Insecure password reset.
- Session fixation.
- Session hijacking.
- Weak MFA implementation.

Prevention:

- MFA.
- Rate limiting.
- Secure session management.
- Strong password-reset controls.

## 4.4 Common VAPT Tools

| Tool | Purpose |
|---|---|
| Nmap | Network discovery and port scanning |
| Burp Suite | Web application security testing |
| Caido | Web traffic interception and testing |
| Nikto | Web server scanning |
| Nessus | Vulnerability scanning |
| OpenVAS | Vulnerability assessment |
| Nuclei | Template-based vulnerability scanning |
| Wireshark | Network packet analysis |
| Metasploit | Controlled exploitation and validation |

A scanner finding is not automatically a confirmed vulnerability. Always validate findings and identify false positives.

## 4.5 CVE, CWE and CVSS

- **CVE:** Common Vulnerabilities and Exposures; provides identifiers for publicly known vulnerabilities.
- **CWE:** Common Weakness Enumeration; categorizes software and hardware weaknesses.
- **CVSS:** Common Vulnerability Scoring System; measures vulnerability severity.

### CVSS v3.1 Severity

| Severity | Score |
|---|---|
| None | 0.0 |
| Low | 0.1–3.9 |
| Medium | 4.0–6.9 |
| High | 7.0–8.9 |
| Critical | 9.0–10.0 |

CVSS severity is not identical to business risk. Asset criticality, exposure and business context also matter.

## 4.6 VAPT Reporting

A professional vulnerability report should include:

- Finding title.
- Affected asset.
- Severity and CVSS score.
- Vulnerability description.
- Evidence and PoC.
- Steps to reproduce.
- Business impact.
- Remediation.
- Retest result.

---

# 5. SOC, SIEM and Security Monitoring

## 5.1 Security Operations Center (SOC)

A SOC monitors, detects, investigates and responds to cybersecurity threats.

Typical responsibilities:

- Continuous security monitoring.
- Security alert triage.
- Log analysis.
- Threat detection.
- Incident investigation.
- Incident escalation.
- Security reporting.

## 5.2 SIEM

SIEM stands for Security Information and Event Management.

A SIEM solution collects logs from multiple sources, correlates events, detects suspicious patterns and generates security alerts.

Examples:

- Splunk.
- IBM QRadar.
- Microsoft Sentinel.
- Elastic Security.

Common log sources:

- Firewalls.
- Windows Event Logs.
- Linux system logs.
- EDR.
- IDS/IPS.
- VPN.
- Authentication systems.
- Servers and applications.

Example:

A user generates multiple failed login attempts followed by a successful login from an unusual location.

A SIEM may correlate these events and generate a suspicious authentication alert.

## 5.3 Security Alert Investigation

A SOC analyst should:

1. Review the alert and severity.
2. Identify affected users, devices and assets.
3. Review timestamps and relevant logs.
4. Correlate related events.
5. Determine whether activity is malicious or benign.
6. Assess potential impact.
7. Escalate or respond according to procedures.
8. Document evidence and actions.

## 5.4 Alert Classification

| Term | Meaning |
|---|---|
| True Positive | Real malicious activity correctly detected |
| False Positive | Benign activity incorrectly flagged |
| True Negative | Benign activity correctly identified |
| False Negative | Malicious activity not detected |

## 5.5 Security Indicators

- **IOC:** Indicator of Compromise; evidence suggesting a system may be compromised.
- **IOA:** Indicator of Attack; behavioral signs of an attack.
- **TTP:** Tactics, Techniques and Procedures; describes attacker behavior.
- **Threat Intelligence:** Information about threats used to improve detection and response.

IOC examples:

- Malicious IP addresses.
- Suspicious domains.
- Known malicious file hashes.
- Unexpected persistence mechanisms.

---

# 6. Incident Response

## 6.1 Incident Response Lifecycle

A commonly used NIST incident response lifecycle includes:

1. Preparation.
2. Detection and Analysis.
3. Containment, Eradication and Recovery.
4. Post-Incident Activity.

### Preparation

Establish response policies, tools, procedures and response teams.

### Detection and Analysis

Identify incidents, investigate evidence and assess severity.

### Containment

Limit the spread and damage of an incident.

### Eradication

Remove malware, malicious files and persistence mechanisms.

### Recovery

Restore affected systems and services.

### Post-Incident Activity

Document lessons learned and improve security controls.

## 6.2 Ransomware Incident Example

Suppose an employee reports inaccessible files and a ransom message.

Appropriate actions:

1. Validate the incident.
2. Isolate the affected endpoint according to procedures.
3. Preserve logs and forensic evidence.
4. Investigate initial infection and lateral movement.
5. Remove the malicious components.
6. Restore from verified clean backups.
7. Monitor for reinfection.
8. Document the incident.

Do not immediately wipe an affected system before collecting necessary evidence unless urgent containment procedures require it.

## 6.3 Incident Response Terminology

| Term | Meaning |
|---|---|
| Containment | Limit incident spread |
| Eradication | Remove the threat |
| Recovery | Restore normal operations |
| Forensics | Investigate digital evidence |
| Chain of Custody | Record evidence handling and transfers |
| Root Cause Analysis | Identify the underlying cause |

---

# 7. Vulnerability Management

Vulnerability Management is a continuous process of identifying, assessing, prioritizing and remediating security weaknesses.

### Vulnerability Management Lifecycle

1. Asset discovery.
2. Vulnerability identification.
3. Risk assessment and prioritization.
4. Remediation planning.
5. Patch or configuration changes.
6. Validation and retesting.
7. Reporting and continuous monitoring.

## 7.1 Patch Management

Security patches fix known vulnerabilities and software weaknesses.

Typical process:

- Identify affected systems.
- Assess severity and business impact.
- Test patches in a controlled environment.
- Deploy patches.
- Verify installation.
- Monitor for issues.

Important distinction:

- Vulnerability scanning identifies weaknesses.
- Patch management fixes applicable software weaknesses.
- Retesting confirms whether remediation was successful.

---

# 8. Identity and Access Management (IAM)

## 8.1 Core Concepts

- **Identity:** Digital representation of a user or entity.
- **Authentication:** Verifies identity.
- **Authorization:** Determines permissions.
- **Provisioning:** Creates accounts and assigns access.
- **Deprovisioning:** Removes accounts and access.
- **Access Review:** Periodically verifies whether permissions remain appropriate.
- **PAM:** Privileged Access Management; controls and monitors high-privilege accounts.

## 8.2 IAM Best Practices

1. Enforce MFA.
2. Apply least privilege.
3. Review access periodically.
4. Remove access promptly when employees leave.
5. Avoid shared administrator accounts.
6. Monitor privileged activities.
7. Use RBAC where appropriate.
8. Separate critical duties.

## 8.3 Privilege Escalation

- **Vertical Privilege Escalation:** A lower-privileged user gains higher privileges.
- **Horizontal Privilege Escalation:** A user accesses another user's resources at the same privilege level.

Example:

User A changes an account identifier in a request and accesses User B's financial information without authorization.

This is horizontal privilege abuse and may indicate IDOR/Broken Access Control.

---

# 9. Cryptography

## 9.1 Encryption vs Hashing vs Encoding

| Encryption | Hashing | Encoding |
|---|---|---|
| Reversible with key | Designed to be one-way | Reversible transformation |
| Protects confidentiality | Supports integrity and password verification | Changes data representation |
| AES, RSA | SHA-256, bcrypt | Base64, URL encoding |

Never confuse Base64 encoding with encryption.

For password storage, use dedicated password hashing algorithms such as Argon2id, bcrypt or scrypt, with appropriate salts and parameters.

## 9.2 Symmetric vs Asymmetric Encryption

### Symmetric Encryption

- Uses the same secret key for encryption and decryption.
- Generally fast.
- Example: AES.

### Asymmetric Encryption

- Uses a public/private key pair.
- Supports encryption and digital signatures.
- Examples: RSA and ECC.

## 9.3 Digital Signatures

Digital signatures help provide:

- Authenticity.
- Integrity.
- Non-repudiation.

Conceptual process:

1. Sender creates a hash of the message.
2. Sender signs the hash using their private key.
3. Receiver verifies the signature using the sender's public key.

## 9.4 TLS and HTTPS

TLS protects communication between clients and servers.

It provides:

- Encryption.
- Integrity.
- Server authentication through digital certificates.

HTTPS uses HTTP over TLS.

---

# 10. Risk Management and ISO 27001

## 10.1 Risk Assessment

A simplified risk calculation:

Risk = Likelihood × Impact

Example:

A critical banking server has an exposed and exploitable vulnerability.

If the likelihood and business impact are both high, the risk may be significant.

### Risk Treatment Options

1. **Avoid:** Stop the risky activity.
2. **Mitigate:** Reduce likelihood or impact.
3. **Transfer:** Shift some financial consequences, such as through insurance.
4. **Accept:** Formally accept the remaining risk.

## 10.2 ISO/IEC 27001

ISO/IEC 27001 is an international standard for establishing, implementing, maintaining and continually improving an Information Security Management System (ISMS).

### ISMS

A structured management system for managing information security risks and controls.

Important concepts:

- Risk assessment.
- Risk treatment.
- Information security policies.
- Statement of Applicability (SoA).
- Internal audit.
- Management review.
- Continual improvement.
- Corrective actions.

## 10.3 PDCA Cycle

- **Plan:** Establish security objectives and controls.
- **Do:** Implement security processes and controls.
- **Check:** Monitor, measure and audit.
- **Act:** Correct issues and improve the ISMS.

## 10.4 ISO 27001:2022 Annex A

ISO/IEC 27001:2022 contains 93 Annex A controls across four themes.

| Theme | Number of Controls |
|---|---:|
| Organizational | 37 |
| People | 8 |
| Physical | 14 |
| Technological | 34 |
| Total | 93 |

Examples:

- Access control.
- Information security awareness.
- Physical entry controls.
- Logging and monitoring.
- Malware protection.
- Backup.
- Vulnerability management.

## 10.5 Compliance and Audit

- **Compliance:** Following applicable laws, regulations, policies and standards.
- **Audit:** Systematically evaluating whether requirements and controls are being followed.
- **Audit Evidence:** Records, logs, policies, approvals and other verifiable information.
- **Nonconformity:** A requirement that has not been fulfilled.

---

# 11. Business Continuity and Disaster Recovery

## 11.1 BCP vs DRP

- **BCP:** Business Continuity Plan; keeps critical business operations running during disruptions.
- **DRP:** Disaster Recovery Plan; restores IT systems and services after a disaster.

## 11.2 RTO and RPO

- **RTO:** Recovery Time Objective; targeted maximum time to restore a service.
- **RPO:** Recovery Point Objective; maximum acceptable data loss measured in time.

Example:

A banking system has:

- RTO = 4 hours.
- RPO = 30 minutes.

Meaning:

The service should be restored within four hours, and data recovery should limit data loss to approximately 30 minutes of transactions.

Other important concepts:

- High Availability.
- Redundancy.
- Failover.
- Backup.
- Disaster Recovery Testing.

---

# 12. Cyber Threats, Malware and Security Awareness

## 12.1 Common Malware Types

| Malware | Description |
|---|---|
| Virus | Attaches to files and spreads when executed |
| Worm | Self-replicates across systems or networks |
| Trojan | Disguises itself as legitimate software |
| Ransomware | Encrypts or blocks access to data |
| Spyware | Secretly collects information |
| Rootkit | Hides malicious activity and maintains privileged access |
| Keylogger | Captures keystrokes |
| Botnet | Network of compromised devices |

## 12.2 Social Engineering

- **Phishing:** Fraudulent messages used to steal information.
- **Spear Phishing:** Targeted phishing.
- **Whaling:** Phishing targeting senior executives.
- **Vishing:** Voice-based phishing.
- **Smishing:** SMS-based phishing.
- **Pretexting:** Using a fabricated identity or story to manipulate victims.

## 12.3 Security Awareness Practices

1. Never share passwords or OTPs.
2. Verify unexpected requests for sensitive information.
3. Avoid unknown attachments and links.
4. Report suspicious messages.
5. Use MFA.
6. Lock devices when unattended.
7. Follow organizational security policies.

---

# 13. Practical Security Scenarios

| Scenario | Investigation Direction |
|---|---|
| Multiple failed login attempts | Review authentication logs, source IP and account activity |
| Unusual successful login | Correlate location, device, time and user behavior |
| Malware alert | Validate alert, isolate endpoint according to procedure and preserve evidence |
| Critical vulnerability | Validate exposure, assess risk and prioritize remediation |
| Unauthorized data access | Review IAM permissions, audit logs and object-level authorization |
| Suspicious outbound traffic | Check destination, process, endpoint and firewall logs |
| Unusual firewall traffic | Investigate source, destination, ports and traffic patterns |
| Employee leaves organization | Revoke accounts, tokens and access privileges |
| Phishing email reported | Analyze sender, headers, links and attachments |
| Backup failure | Investigate backup logs and validate recovery capability |

### Golden Rule for Security Analysts

Do not immediately jump to conclusions.

Follow a structured approach:

1. Investigate.
2. Validate evidence.
3. Assess impact.
4. Follow established procedures.
5. Escalate when necessary.
6. Document all actions.

---

# 14. Quick Revision Sheet

| Topic | Important Answer |
|---|---|
| CIA Triad | Confidentiality, Integrity, Availability |
| IDS vs IPS | Detect vs Detect and Prevent |
| SIEM | Centralized log collection and correlation |
| EDR | Endpoint Detection and Response |
| DNS | Port 53 |
| HTTPS | Port 443 |
| SSH | Port 22 |
| RDP | Port 3389 |
| HTTP | Port 80 |
| CVSS Critical | 9.0–10.0 |
| Hashing | One-way transformation |
| AES | Symmetric encryption |
| RSA | Asymmetric cryptography |
| RTO | Recovery Time Objective |
| RPO | Recovery Point Objective |
| ISO 27001 | Information Security Management System |
| MFA | Multiple authentication factors |
| RBAC | Role-Based Access Control |
| DLP | Data Loss Prevention |
| IOC | Indicator of Compromise |
| PAM | Privileged Access Management |
| BCP | Business Continuity Plan |
| DRP | Disaster Recovery Plan |

---

## Final Preparation Advice

Focus on understanding security concepts rather than memorizing definitions alone.

For an Information Security Analyst position, the ability to investigate suspicious activities, validate vulnerabilities, assess business impact, recommend remediation and document findings is particularly important.

**End of Study Guide.**
