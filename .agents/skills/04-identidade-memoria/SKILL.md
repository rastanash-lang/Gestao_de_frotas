---
name: 04-identidade-memoria
description: Define o padrão tecnológico (Flutter/APK ou PWA), a identidade visual responsiva para celular e tablet e a memória de decisões do projeto.
---

# Padrão Tecnológico (Custo Zero)
- **Plataforma Alvo:** Aplicativo Android nativo (`.apk`) compilado para **Celular e Tablet** (com suporte opcional a Web/Desktop).
- **Framework e Linguagem:** **Flutter + Dart** (Material 3), priorizando pacotes oficiais e leves.
- **Banco de Dados:**
  - **Local (Offline-First):** **SQLite (`sqflite`)** ou **Isar / Hive** salvo direto no aparelho.
  - **Nuvem (Opcional/Gratuito):** **Supabase (`supabase_flutter`)** caso precise sincronizar entre celular e tablet.
- **Notificações / Alertas:** Notificações locais nativas (`flutter_local_notifications`) + integração direta via link/intent para WhatsApp (`url_launcher`).

# Identidade Visual e Usabilidade (Celular e Tablet)
- **Layout Responsivo Adaptativo:**
  - **Celular (< 600dp):** Navegação inferior (`NavigationBar`), listas em coluna única e botões grandes (altura mínima de 48dp) para uso com uma mão.
  - **Tablet (>= 600dp):** Uso de `NavigationRail` lateral ou layout mestre-detalhe (lista à esquerda, detalhes do veículo/IPVA à direita) para aproveitar a tela maior.
- **Semáforo de Alertas:** Usar cores claras e consistentes para prazos e status:
  - Verde: Em dia / Pago (mais de 30 dias).
  - Amarelo: Atenção (entre 15 e 30 dias para vencer).
  - Vermelho: Urgente / Vencido (7 dias ou menos).
- **Formatação:** Moeda em Real (`R$ 0,00`) e datas no padrão brasileiro (`DD/MM/AAAA`).

# Memória de Decisões do Projeto
*(Registre aqui escolhas específicas tomadas durante o projeto)*
- Stack definida em Flutter/Dart para gerar APK instalável diretamente no Android (celular e tablet).
- Offline-first priorizado para funcionamento rápido em campo sem depender de sinal de internet.
