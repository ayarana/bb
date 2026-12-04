# bb

Kit de ferramentas de recon pra bug bounty focando no que é de graça. A base é a lista do OFJAAAH ([KingOfBugBountyTips](https://github.com/OFJAAAH/KingOfBugBountyTips)), mas ela já é antiga, então tirei o que ficou obsoleto (recon.dev, jldc.me, bufferover.run, Gospider, Jaeles) e troquei pelo que o pessoal realmente usa hoje (Katana, Nuclei, Trufflehog, Findomain, Puredns, Massdns, entre outras).

`bash install-wsl.sh` deve ser executado dentro do WSL (Ubuntu) pra instalar as ferramentas. Há ferramentas em Go, sqlmap, templates do nuclei, padrões do gf, lista de resolvers e as wordlists do SecLists que os comandos usam. É WSL porque puredns, massdns e shuffledns, o jeito atual de fazer brute-force de DNS em massa, não têm build nativo pra Windows - e eu tô com preguiça de fazer dual boot, que seria minha única opção no momento :').

Os comandos encadeados ficam em [COMANDOS.md](./COMANDOS.md), como `subfinder | httpx | katana | gf | qsreplace`, do mesmo jeito do repositório do OFJAAH.

Deve ser usado para bug bounty.
