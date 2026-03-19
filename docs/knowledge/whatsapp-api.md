# WhatsApp API Migration Notes

## Current Integration (Z-API)

- **Receive**: Webhook node receives messages from Z-API
- **Send**: HTTP Request nodes POST to `https://api.z-api.io/instances/{instanceId}/token/{token}/send-text`
- **Send nodes**: `enviar_mensagem_whatsapp`, `enviar_mensagem_whatsapp1`, `whatsapp2`, `whatsapp4`, `mensagem transferencia para humano`
- **Payload parsing**: `parametros` node extracts phone, name, message, type, audio/image URLs from Z-API webhook payload
- **Message types handled**: text, audio (via Whisper transcription), image (via GPT-4O OCR)

## Migration Scope

- **Webhook node**: Payload structure will change (Z-API format -> WhatsApp Business API format)
- **parametros node**: Field extraction logic needs updating for new payload format
- **HTTP Request nodes (5 total)**: URL, headers, and body format change
- **Media handling**: Audio/image download URLs will differ
- **Official number**: Already available

## Migration Checklist

- [ ] Set up WhatsApp Business Account and API access
- [ ] Configure webhook endpoint for incoming messages
- [ ] Map Z-API payload fields to WhatsApp Business API payload fields
- [ ] Update `parametros` node for new payload extraction
- [ ] Update all HTTP Request send nodes (5 nodes)
- [ ] Register message templates if needed
- [ ] Update media download logic for audio/image
- [ ] Test all message types: text, audio, image
- [ ] Test full qualification flow end-to-end
- [ ] Monitor for 48-hour post-migration
