# Business Rules

## 7-Stage Qualification Script

1. **Opening** — Introduce Gabi, establish rapport
2. **Immediate filter** — Distinguish job seekers from business owners (only qualify business owners)
3. **Conversational sounding** — Collect company info (cargo, nivel, faturamento, ramo, etc.)
4. **Connect pain to value** — Link hiring challenges to eContrate's solution
5. **Call invite** — Propose appointment with specialist
6. **Pre-scheduling data** — Collect email, preferred date/time
7. **Invisible handoff** — Call google_calendar1 to book, confirm with lead

## Lead Status Flow

```
BASE → EM CONTATO → QUALIFICADO → AGENDADO
                                ↘ PERDIDO (vacuum exhausted after 3 follow-ups)
```

- `BASE`: Lead entered from form, no contact yet
- `EM CONTATO`: First WhatsApp interaction happened
- `QUALIFICADO`: Lead passed filter + sounding stages
- `AGENDADO`: Appointment booked with specialist (set via `status_crm: agendado` output field)
- `PERDIDO`: 3 vacuum follow-ups exhausted with no response

## Pricing Model (eContrate services)

- Opening fee: R$ 300
- Success fee: 1× hired salary (minimum R$ 2,000)
- 30-day free replacement guarantee
- Volume discounts for multiple positions

## Behavioral Profiling

Triggered after 10+ messages OR 1,000+ characters in conversation.

| Profile | Traits | Agent Adaptation |
|---|---|---|
| **Shark** | Direct, impatient, results-focused | Be concise, skip small talk, lead with ROI |
| **Eagle** | Analytical, detail-oriented, needs data | Provide numbers, specifics, logical arguments |
| **Wolf** | Collaborative, relationship-first | Build rapport, emphasize partnership |
| **Cat** | Cautious, risk-averse, needs reassurance | Offer guarantees, reduce perceived risk |
| **Neutro** | Balanced, no dominant profile | Standard approach |

Profile is cached in Redis (`temperamento:{phone}`, TTL: 30 days) and saved to ClickUp custom field (`perfil_comportamental`).
