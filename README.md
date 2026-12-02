
# Fábrica de Apps com Agent Skills

Template reutilizável para desenvolvimento de aplicativos Mobile-First / PWA utilizando **Google AI Studio** + **GitHub**.

## Fluxo de Trabalho
1. Configure o prompt **`Mestre de Projetos`** no Google AI Studio usando o conteúdo de `docs/00-PROMPT-MESTRE.md` nas *System Instructions*.
2. **Requisitos (`01-requisitos`):** Defina o escopo e salve em `docs/01-DRS.md`.
3. **Auditoria (`02-grill-me`):** Valide regras de negócio e casos de borda antes de codificar.
4. **Arquitetura (`03-arquitetura-dados` + `04-identidade-memoria`):** Gere o modelo do banco e o plano de etapas em `docs/02-ARQUITETURA.md`.
5. **Desenvolvimento (`05-coding`):** Implemente uma etapa por vez e faça commit no GitHub.
6. **Revisão (`06-qa-revisor`):** Valide cálculos, datas e responsividade mobile antes de finalizar.
