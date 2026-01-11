# Rhizome

Central knowledge graph for toxicology evidence — connecting chemicals, targets, claims, and predictions.

> *A rhizome has no beginning or end; it is always in the middle, between things, interbeing, intermezzo.* — Deleuze & Guattari

## Overview

Rhizome is a NebulaGraph-based knowledge graph that integrates toxicology data from multiple sources:

| Source | Data |
|--------|------|
| **[PROVETox](https://github.com/insilica/PROVETox)** | Literature claims with provenance, EATS modalities |
| **[ToxJobs](https://jobs.toxindex.com)** | QSAR predictions, compound profiles |
| **[BioBricks](https://github.com/biobricks-ai)** | ChEMBL, CompTox, drug-target interactions, binding data |

## Graph Schema

### Nodes

| Type | Key Properties | Sources |
|------|---------------|---------|
| `Chemical` | inchikey, cas, dsstox_id, smiles, name | All |
| `Target` | uniprot_id, gene_symbol, name | BioBricks, PROVETox |
| `Pathway` | kegg_id, reactome_id, name | BioBricks |
| `Endpoint` | name, category (hepatotox, cardiotox, etc.) | All |
| `Study` | doi, pmid, title, year | PROVETox |
| `Claim` | text, confidence, effect_direction | PROVETox |
| `Prediction` | model, value, confidence | ToxJobs |

### Edges

| Type | From → To | Description |
|------|-----------|-------------|
| `BINDS_TO` | Chemical → Target | Binding interaction |
| `INHIBITS` | Chemical → Target | Inhibition |
| `ACTIVATES` | Chemical → Target | Activation |
| `CAUSES` | Chemical → Endpoint | Toxicity association |
| `SUPPORTS` | Claim → Claim | Evidence agreement |
| `CONFLICTS_WITH` | Claim → Claim | Evidence disagreement |
| `EXTRACTED_FROM` | Claim → Study | Provenance |
| `PREDICTED_BY` | Prediction → Chemical | Model output |
| `METABOLITE_OF` | Chemical → Chemical | Metabolic relationship |
| `IN_PATHWAY` | Target → Pathway | Pathway membership |

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                         Clients                                  │
│  PROVETox │ ToxJobs API │ BioBricks Loaders │ SPARQL/GraphQL    │
└─────────────────────────┬───────────────────────────────────────┘
                          │
┌─────────────────────────▼───────────────────────────────────────┐
│                    NebulaGraph Cluster                           │
│  ┌─────────┐  ┌─────────┐  ┌─────────┐                          │
│  │ graphd  │  │ graphd  │  │ graphd  │  Query layer              │
│  └────┬────┘  └────┬────┘  └────┬────┘                          │
│       └────────────┼────────────┘                                │
│  ┌─────────┐  ┌────▼────┐  ┌─────────┐                          │
│  │storaged │  │storaged │  │storaged │  Storage layer            │
│  └─────────┘  └─────────┘  └─────────┘                          │
│  ┌─────────────────────────────────────┐                         │
│  │              metad                   │  Metadata               │
│  └─────────────────────────────────────┘                         │
└─────────────────────────────────────────────────────────────────┘
```

## Quick Start

### Local Development

```bash
# Start NebulaGraph cluster
docker compose up -d

# Wait for cluster to be ready
./scripts/wait-for-nebula.sh

# Initialize schema
nebula-console -addr localhost -port 9669 -u root -p nebula -f schema/init.ngql

# Load sample data
python loaders/load_sample.py
```

### Query Examples

```ngql
-- Find all claims about BPA
MATCH (c:Chemical)-[:SUBJECT_OF]->(claim:Claim)
WHERE c.name == "Bisphenol A"
RETURN claim.text, claim.confidence, claim.effect_direction;

-- Find conflicting evidence
MATCH (c1:Claim)-[:CONFLICTS_WITH]->(c2:Claim)
WHERE c1.chemical_name == "BPA"
RETURN c1.text, c2.text, c1.study_pmid, c2.study_pmid;

-- Chemical-target-pathway traversal
MATCH (chem:Chemical)-[:BINDS_TO]->(t:Target)-[:IN_PATHWAY]->(p:Pathway)
WHERE chem.cas == "80-05-7"
RETURN chem.name, t.gene_symbol, p.name;

-- Aggregate predictions for a compound
MATCH (p:Prediction)-[:PREDICTED_FOR]->(c:Chemical)
WHERE c.smiles == "CC(=O)Oc1ccccc1C(=O)O"
RETURN p.model, p.endpoint, p.value, p.confidence;
```

## Infrastructure

Terraform configuration for GCP deployment in `terraform/`:

- NebulaGraph cluster on GKE or Compute Engine
- Cloud Storage for backups
- Load balancer for graphd endpoints
- Monitoring and alerting

## Project Structure

```
rhizome/
├── terraform/           # GCP infrastructure
│   ├── main.tf
│   ├── nebula.tf
│   └── variables.tf
├── schema/              # Graph schema definitions
│   ├── init.ngql        # NebulaGraph schema
│   └── schema.py        # Python schema classes
├── loaders/             # Data loading scripts
│   ├── provetox.py      # Load PROVETox claims
│   ├── biobricks.py     # Load BioBricks data
│   └── toxjobs.py       # Load ToxJobs predictions
├── docker-compose.yml   # Local development
└── scripts/             # Utility scripts
```

## Labels

All GCP resources tagged with:

```hcl
labels = {
  repo        = "rhizome"
  managed_by  = "terraform"
  project     = "toxindex"
  team        = "insilica"
}
```

## License

MIT
