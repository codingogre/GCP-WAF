# Cloud Armor Rule Priority Reference

This document maps priority numbers to rule types for easy log analysis.

## Priority Mapping

When analyzing logs, look at the `jsonPayload.enforcedSecurityPolicy.priority` field:

| Priority | Rule Type | Description |
|----------|-----------|-------------|
| **1000** | SQL Injection (SQLI) | Blocks SQL injection attempts |
| **1100** | Cross-Site Scripting (XSS) | Blocks XSS attacks |
| **1200** | Local File Inclusion (LFI) | Blocks path traversal/LFI attacks |
| **1300** | Remote Code Execution (RCE) | Blocks RCE attempts |
| **1400** | Remote File Inclusion (RFI) | Blocks RFI attacks |
| **1500** | Method Enforcement | Blocks invalid HTTP methods |
| **1600** | Scanner Detection | Blocks security scanner traffic |
| **1700** | Protocol Attacks | Blocks protocol-level attacks |
| **1800** | PHP Injection | Blocks PHP-specific injection attacks |
| **1900** | Session Fixation | Blocks session fixation attempts |
| **100-199** | Rate Limiting | Custom rate limiting rules |
| **200-299** | Geo-blocking | Geographic access controls |
| **2147483647** | Default Rule | Allow all (default fallback) |

## Example Log Analysis

When you see this in logs:
```json
"enforcedSecurityPolicy": {
  "name": "gaig-pdf-armor-policy",
  "priority": 1000,
  "outcome": "DENY",
  "configuredAction": "DENY_403"
}
```

**Priority 1000** = **SQL Injection attack was blocked**

## Elasticsearch Query Examples

Filter by attack type using priority:

```
# SQL Injection attacks
jsonPayload.enforcedSecurityPolicy.priority: 1000

# XSS attacks
jsonPayload.enforcedSecurityPolicy.priority: 1100

# All OWASP attacks (1000-1900)
jsonPayload.enforcedSecurityPolicy.priority >= 1000 AND jsonPayload.enforcedSecurityPolicy.priority < 2000

# Rate limited requests
jsonPayload.enforcedSecurityPolicy.priority >= 100 AND jsonPayload.enforcedSecurityPolicy.priority < 200
```

## Creating Dashboards

Use priority ranges to create visual dashboards:
- **1000-1900**: OWASP Top 10 protections
- **100-199**: Rate limiting events
- **200-299**: Geo-blocking events
- **2147483647**: Allowed traffic

## Adding Custom Rules

Follow the priority convention:
- **1000-1999**: WAF/OWASP rules
- **100-199**: Rate limiting
- **200-299**: Geo-blocking
- **300-399**: Custom IP blocking
- **400-499**: Custom URL/path rules
- **500-999**: Other custom rules
