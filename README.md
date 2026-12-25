# blairpage-ats-outliers

Parses **your real resume (`index.html`)** into a Neo4j skill graph, ATS-scores job postings against it, and sifts out **outlier** jobs: strong matches that miss only 1-2 non-critical skills. Deployable to AWS ECS Fargate, with a glassmorphism dashboard.

## Pipeline

1. **Parse** (`scripts/common.py`): reads `index.html` with BeautifulSoup, nothing hardcoded.
   - `.matrix-card` blocks become the skill tree (headings such as *Databases* become categories; the Origins and Gaming/Creative cards are skipped).
   - `.cert-card` and `.tt-course` entries become credentials; keywords map them to skills (e.g. "MongoDB for DBAs" -> `mongodb`).
   - `.timeline-item` entries become experience nodes, linked to skills found in their text.
   - Skills mentioned only in prose (e.g. Docker, Terraform) are kept as weaker evidence.
2. **Ingest** (`scripts/parse_and_ingest.py`): writes the graph to Neo4j:
   `(Candidate)-[:HAS_SKILL {source,weight,evidence}]->(Skill)-[:IN_CATEGORY]->(Category)`, `(Credential)-[:VALIDATES]->(Skill)`, `(Experience)-[:USED]->(Skill)`, `(Job)-[:REQUIRES {critical}]->(Skill)`.
3. **ATS score** (`scripts/process_outliers.py`): per job, weighted keyword coverage x 100. Critical skills count double. Evidence weights: matrix/credential 1.0, implied 0.8, prose-only 0.6.
4. **Sift outliers**: ATS score >= `--min-score` (default 55; use 50-60), 1 to `--max-missing` (default 2) missing skills, none critical. Output: `web/analysis.json`.

## Files

| Path | Purpose |
|---|---|
| `index.html` | Source resume (the page being parsed) |
| `data/jobs.json` | Sample postings with required skills and a `critical` flag; replace with real postings |
| `scripts/` | `common.py`, `parse_and_ingest.py`, `process_outliers.py` |
| `web/` | Dashboard (`index.html`, `app.js`, `style.css`) plus a prebuilt `analysis.json` |
| `docker/Dockerfile.app` | Image: ingest, score, serve on 8080 |
| `terraform/` | ECS Fargate: Neo4j on EFS, Cloud Map DNS, ALB, app service |
| `build_zip.py` | Packages the repo into `dist/blairpage-ats-outliers.zip` (no `__MACOSX` / `.DS_Store`) |

## Run locally

```bash
pip install -r requirements.txt
python scripts/process_outliers.py --offline       # no Neo4j needed
python -m http.server 8080                         # open http://localhost:8080/web/

docker run -d -p 7687:7687 -e NEO4J_AUTH=neo4j/changeme123 neo4j:5-community
python scripts/parse_and_ingest.py && python scripts/process_outliers.py --min-score 60 --max-missing 1
```
The dashboard sliders re-sift outliers in the browser from `analysis.json`.

## Deploy to AWS

```bash
aws ecr create-repository --repository-name blairpage-ats-outliers
docker build -f docker/Dockerfile.app -t <acct>.dkr.ecr.<region>.amazonaws.com/blairpage-ats-outliers:latest .
docker push <acct>.dkr.ecr.<region>.amazonaws.com/blairpage-ats-outliers:latest
cd terraform && terraform init
terraform apply -var 'neo4j_password=<strong-password>' -var 'app_image=<ecr-uri>:latest'
```
Open the `dashboard_url` output. The Neo4j password is a plain task environment variable (use Secrets Manager for production), the ALB is HTTP-only, and the default VPC in `us-west-2` is assumed.

## Notes

Images referenced by `index.html` (e.g. `BlairPageImages/`) are not bundled; the parser only needs the HTML. Update `data/jobs.json` with real postings to get meaningful outliers.
