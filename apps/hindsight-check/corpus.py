import json
from pathlib import Path
from random import Random

ROOT = Path(__file__).parent
REGIONS = "Amber Blue Copper Green Grey Ivory Rose Silver".split()
SITES = "Bay Creek Depot Field Gate Hill Lake Mill Park Pier Port Ridge Square Station Vale Wharf".split()

# Each pair shares a site and topic. Vary the answer independently of the site name.
PAIRS = [
    ("correction", "When is downtime currently allowed at {site}?",
     "{site} moved its maintenance window to {a}, superseding the earlier schedule.",
     "{site} scheduled maintenance on {b}.", ["Monday", "Wednesday", "Friday", "Sunday"]),
    ("correction", "Who now signs off on releases at {site}?",
     "{site} transferred final deployment approval to {a}.",
     "At {site}, {b} was appointed to approve deployments.", ["Iris", "Theo", "Nora", "Felix"]),
    ("en-de", "Where does {site} store its emergency key?",
     "In {site} liegt der Notschlüssel {a}.", "In {site} liegt die Besucherkarte {b}.",
     ["im Tresor", "am Empfang", "im Wachraum", "im Büro"]),
    ("de-en", "Wie lange bewahrt {site} die Sicherungen der Datenbank auf?",
     "{site} keeps database backups for {a} days.", "{site} retains audit logs for {b} days.",
     ["14", "30", "60", "90"]),
    ("preference", "How does {site} want to be notified about routine work?",
     "{site} prefers {a} for planned repairs.", "{site} requests {b} for urgent incidents.",
     ["email", "a phone call", "a text message", "a ticket"]),
    ("event", "What caused the April 12 power cut at {site}?",
     "On April 12 the lights went out at {site} due to {a}.",
     "On April 2 the lights went out at {site} due to {b}.",
     ["a faulty breaker", "a storm", "a severed cable", "a battery failure"]),
    ("en-de", "What must happen before the old server at {site} is retired?",
     "In {site} darf der alte Server erst nach {a} abgeschaltet werden.",
     "In {site} darf der alte Router erst nach {b} abgeschaltet werden.",
     ["dem Lasttest", "der Freigabe", "der Inventur", "dem Umzug"]),
    ("de-en", "Warum wurde die Lieferung nach {site} verschoben?",
     "The shipment to {site} was delayed by {a}.", "The pickup from {site} was delayed by {b}.",
     ["fog", "roadworks", "a strike", "a fuel shortage"]),
]


def corpus():
    items = json.loads((ROOT / "retain.json").read_text())["items"]
    cases = json.loads((ROOT / "cases.json").read_text())
    rng = Random(1374)
    sites = [f"{region} {site}" for region in REGIONS for site in SITES]
    rng.shuffle(sites)
    for i, site in enumerate(sites):
        for j, (category, question, target, contrast, choices) in enumerate(PAIRS):
            a, b = rng.sample(choices, 2)
            ids = [f"site-{i}-{j}-{k}" for k in range(2)]
            for k, text in enumerate((target, contrast)):
                day = 2 if k and category in ("event", "correction") else 12
                items.append(dict(document_id=ids[k], content=text.format(site=site, a=a, b=b),
                                  timestamp=f"2026-04-{day:02d}T12:00:00Z"))
            if j == i % len(PAIRS):
                request = dict(query=question.format(site=site), budget="mid", max_tokens=2048,
                               query_timestamp="2026-04-20T12:00:00Z", trace=False)
                cases.append(dict(category=category, expected=ids[0], contrast=ids[1], request=request))
                if category in ("correction", "event"):
                    historical = {
                        0: "What maintenance day was scheduled for {site} on April 2?",
                        1: "Who held deployment approval at {site} on April 2?",
                        5: "What caused the April 2 power cut at {site}?",
                    }
                    earlier = {**request, "query": historical[j].format(site=site)}
                    cases.append(dict(category="historical", expected=ids[1], contrast=ids[0], request=earlier))
    rng.shuffle(items)
    items.sort(key=lambda item: item["timestamp"])
    rng.shuffle(cases)
    return items, cases
