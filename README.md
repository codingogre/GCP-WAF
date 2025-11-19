# GCP Cloud Armor WAF for Cloud Run

This project sets up an HTTP(S) Load Balancer with Cloud Armor WAF protection for your Cloud Run service, providing enterprise-grade security without sacrificing serverless benefits.

## Architecture

```
Internet → Cloud Load Balancer + Cloud Armor → Serverless NEG → Cloud Run
```

## Features

- **OWASP Top 10 Protection**: SQL injection, XSS, LFI, RCE, RFI, and more
- **Rate Limiting**: Prevent DDoS and brute force attacks
- **Geo-blocking**: Block or allow traffic from specific countries
- **SSL/TLS**: Managed SSL certificates with automatic renewal
- **Static IP**: Stable IP address for your service
- **Logging & Monitoring**: Comprehensive request logging and security analytics

## Prerequisites

- Google Cloud Project with billing enabled
- `gcloud` CLI installed and authenticated
- Cloud Run service deployed (use `../GAIC-PDF-Website/deploy.sh`)

## Quick Start

### 1. Deploy Cloud Run Service (if not already deployed)

```bash
cd ../GAIC-PDF-Website
./deploy.sh
```

### 2. Set Up Load Balancer with Cloud Armor

```bash
chmod +x *.sh
./setup-lb-armor.sh
```

This will create:
- Serverless Network Endpoint Group (NEG)
- Backend Service with Cloud Armor policy
- URL Map and HTTP(S) proxies
- Global static IP address
- HTTP forwarding rule (port 80)

**Note**: It takes 5-10 minutes for the load balancer to become fully operational.

### 3. Set Up HTTPS/SSL

#### Option A: With a Custom Domain (Recommended for Production)

First, point your domain's A record to the Load Balancer IP, then:

```bash
./setup-ssl.sh yourdomain.com
```

SSL certificate provisioning takes 15-60 minutes.

#### Option B: Without a Domain (Development/Testing)

If you don't have a domain, you can use a self-signed certificate:

```bash
./setup-self-signed-ssl.sh
```

**Note**: Browsers will show security warnings. You'll need to click "Advanced" and proceed anyway.

#### Option C: No HTTPS (HTTP Only)

Just use the Load Balancer IP with HTTP:
```
http://YOUR_LB_IP
```

**Don't have a domain?** See the [No Domain Options](#no-domain-options) section below.

### 4. Add Additional Protection (Optional)

**Rate Limiting:**
```bash
./add-rate-limiting.sh
```
- Limits: 100 requests/minute per IP
- Global: 1000 requests/minute

**Geo-blocking:**
```bash
./add-geo-blocking.sh
```
Options:
- Block high-risk countries (CN, RU, KP, IR)
- US-only access

### 5. Test WAF Protection

```bash
./test-waf.sh
```

This script tests:
- Normal requests (should pass)
- SQL injection attacks (should be blocked)
- XSS attacks (should be blocked)
- LFI/RCE attempts (should be blocked)
- Invalid HTTP methods (should be blocked)

## Cloud Armor Security Rules

The setup includes these preconfigured OWASP protection rules:

| Priority | Rule | Description |
|----------|------|-------------|
| 1000 | SQL Injection | Blocks SQL injection attempts |
| 1001 | XSS | Blocks cross-site scripting |
| 1002 | LFI | Blocks local file inclusion |
| 1003 | RCE | Blocks remote code execution |
| 1004 | RFI | Blocks remote file inclusion |
| 1005 | Method Enforcement | Blocks invalid HTTP methods |
| 1006 | Scanner Detection | Blocks security scanners |
| 1007 | Protocol Attacks | Blocks protocol-level attacks |
| 1008 | PHP Injection | Blocks PHP injection attacks |
| 1009 | Session Fixation | Blocks session fixation attacks |

## Monitoring & Logs

### View Logs

```bash
./view-logs.sh
```

Options:
1. All Load Balancer requests
2. Blocked requests only
3. Rate limited requests
4. Requests by country
5. Detailed JSON logs

### Real-time Log Streaming

```bash
gcloud logging tail 'resource.type="http_load_balancer"'
```

### View Security Policy

```bash
gcloud compute security-policies describe gaig-pdf-armor-policy
```

### Check SSL Certificate Status

```bash
gcloud compute ssl-certificates list
gcloud compute ssl-certificates describe gaig-pdf-ssl-cert --global
```

## Cost Considerations

Approximate monthly costs (US region):

- Load Balancer: ~$18-25/month (base + per GB)
- Cloud Armor: ~$5-10/month (policy + requests)
- Static IP: ~$7/month (if unused)
- Cloud Run: Pay per use (existing costs)

**Total additional cost**: ~$30-40/month

## No Domain Options

If you don't have a custom domain, here are your options:

### Option 1: Use HTTP Only (Simplest)

Access via the Load Balancer IP address:
```
http://YOUR_LB_IP
```

**Pros**: No setup needed, instant access
**Cons**: No encryption, browsers show "Not Secure"

### Option 2: Self-Signed Certificate (Development)

Use the self-signed SSL script:
```bash
./setup-self-signed-ssl.sh
```

Access via: `https://YOUR_LB_IP`

**Pros**: HTTPS enabled, good for testing
**Cons**: Browser security warnings (safe to ignore for your own testing)

### Option 3: Get a Free Domain

Free domain services:
- **Freenom** (freenom.com) - Free .tk, .ml, .ga, .cf, .gq domains
- **DuckDNS** (duckdns.org) - Free subdomain like yourname.duckdns.org
- **No-IP** (noip.com) - Free dynamic DNS subdomain
- **eu.org** - Free .eu.org subdomains

Then use `./setup-ssl.sh yourdomain.com`

### Option 4: Buy a Cheap Domain ($1-12/year)

Registrars:
- **Namecheap** - Domains from $1/year
- **Porkbun** - Very affordable
- **Google Domains** (Squarespace) - $12/year
- **Cloudflare** - Competitive pricing

### Recommendation

- **Production**: Get a real domain (Option 4)
- **Development/Testing**: Use HTTP or self-signed SSL (Options 1-2)
- **Learning/Demo**: Free domain (Option 3)

## Configuration

All configuration is in the scripts. Key variables:

```bash
PROJECT_ID="primal-carport-153214"
SERVICE_NAME="gaig-pdf-website"
REGION="us-central1"
```

## Customization

### Add Custom WAF Rules

```bash
gcloud compute security-policies rules create <PRIORITY> \
  --security-policy=gaig-pdf-armor-policy \
  --expression="<EXPRESSION>" \
  --action="deny-403" \
  --description="<DESCRIPTION>"
```

Example - Block specific IP:
```bash
gcloud compute security-policies rules create 500 \
  --security-policy=gaig-pdf-armor-policy \
  --expression="origin.ip == '1.2.3.4'" \
  --action="deny-403" \
  --description="Block malicious IP"
```

Example - Allow only specific user agents:
```bash
gcloud compute security-policies rules create 501 \
  --security-policy=gaig-pdf-armor-policy \
  --expression="!has(request.headers['user-agent'])" \
  --action="deny-403" \
  --description="Block requests without user agent"
```

### Modify Rate Limits

Edit `add-rate-limiting.sh` and change:
```bash
--rate-limit-threshold-count=100  # Change to your desired limit
--rate-limit-threshold-interval-sec=60  # Time window in seconds
```

## Cleanup

To remove all resources (keeps Cloud Run service):

```bash
./cleanup.sh
```

This deletes:
- Load Balancer components
- Serverless NEG
- Cloud Armor policy
- SSL certificates
- Static IP address

Your Cloud Run service remains untouched.

## Troubleshooting

### Load Balancer returns 502

- Wait 5-10 minutes after setup
- Verify Cloud Run service is running: `gcloud run services list`
- Check backend health: `gcloud compute backend-services get-health gaig-pdf-backend --global`

### SSL certificate not provisioning

- Verify DNS A record points to Load Balancer IP
- Wait up to 60 minutes for provisioning
- Check status: `gcloud compute ssl-certificates describe gaig-pdf-ssl-cert --global`

### WAF rules not blocking attacks

- Verify security policy is attached: `gcloud compute backend-services describe gaig-pdf-backend --global`
- Check rule priorities don't conflict
- View logs: `./view-logs.sh`

### High costs

- Reduce rate limits
- Remove unused SSL certificates
- Consider Cloud Armor managed protection tiers
- Monitor egress bandwidth

## Advanced Features

### Enable Adaptive Protection (DDoS)

```bash
gcloud compute security-policies update gaig-pdf-armor-policy \
  --enable-layer7-ddos-defense
```

### Add Custom Bot Management

```bash
gcloud compute security-policies rules create 300 \
  --security-policy=gaig-pdf-armor-policy \
  --expression="request.headers['user-agent'].contains('bot')" \
  --action="deny-403" \
  --description="Block common bots"
```

### Export Logs to BigQuery

```bash
gcloud logging sinks create waf-logs-sink \
  bigquery.googleapis.com/projects/primal-carport-153214/datasets/waf_logs \
  --log-filter='resource.type="http_load_balancer"'
```

## Resources

- [Cloud Armor Documentation](https://cloud.google.com/armor/docs)
- [Load Balancing Documentation](https://cloud.google.com/load-balancing/docs)
- [Cloud Run with Load Balancer](https://cloud.google.com/run/docs/mapping-custom-domains)
- [Security Policy Rules](https://cloud.google.com/armor/docs/security-policy-concepts)

## Support

For issues or questions:
1. Check logs: `./view-logs.sh`
2. Review [GCP Status Dashboard](https://status.cloud.google.com)
3. Contact GCP Support

## License

This project is provided as-is for use with your GCP infrastructure.
