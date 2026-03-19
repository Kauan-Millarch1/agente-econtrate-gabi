# Salesforce Migration Notes

> **Status: NOT CONFIRMED -- Only preparation notes**

## Current Integration (ClickUp)

- **Authentication**: OAuth2
- **Nodes (8)**: Get many tasks, atualizar_conversa (x3), atualizar_conversa5, tag_em_contato, etiqueta transferido, Get many tasks2
- **Tool workflows (2)**: `clickup_agente` (ID: d6j0bzfZwVJeCnMF), tool nodes: `pegar_crm`, `tag_task`
- **Conversation logging**: ClickUp task comments with user/agent prefixes
- **Tags**: qualificado, desqualificado, em contato, transferido

## Custom Fields to Migrate (13)

| ClickUp Field | Type | Salesforce Equivalent |
|---|---|---|
| nome_empresa | text | Account.Name (TBD) |
| email | text | Contact.Email (TBD) |
| nivel_vaga | text | Opportunity.Custom (TBD) |
| cargo | text | Opportunity.Custom (TBD) |
| tipo_vaga | text | Opportunity.Custom (TBD) |
| estado | text | Account.BillingState (TBD) |
| faturamento | text | Account.AnnualRevenue (TBD) |
| pessoas_time | text | Account.Custom (TBD) |
| campo_indicacao | text | Lead.LeadSource (TBD) |
| valor_salario | text | Opportunity.Custom (TBD) |
| ramo_empresa | text | Account.Industry (TBD) |
| vagas_abertas | text | Opportunity.Custom (TBD) |
| perfil_comportamental | text | Contact.Custom (TBD) |

## Migration Risks

- Comment-based conversation logging needs Salesforce equivalent (Chatter? Activity?)
- Tag system needs mapping to Salesforce record types or picklist values
- Lead lookup currently by phone filter on ClickUp tasks -- needs equivalent in Salesforce
- Two separate tool workflows need rewriting
