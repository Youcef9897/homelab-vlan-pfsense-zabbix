# Problèmes rencontrés et résolus

**Navigation :** [Accueil](../README.md) · [Partie A](partie-a-vlan.md) · [Partie B](partie-b-pfsense-zabbix.md) · [Partie C](partie-c-windows-server.md) · [Partie D](partie-d-securite-exploitation.md) · [Partie E](partie-e-siem-wazuh.md) · [Détection et incidents](detection-et-incidents.md) · [Adressage](plan-adressage.md) · [Règles pfSense](regles-pfsense.md) · [Tests](tests-et-supervision.md) · Problèmes résolus · [Étapes](feuille-de-route.md)

> Garder une trace des erreurs fait partie des objectifs du projet. Voici les problèmes rencontrés, avec le symptôme, la démarche de diagnostic et la solution.

## 1. Un trunk mal configuré sur le switch (partie A)

**Symptôme.** Une fois la configuration terminée, plus aucun ping ne passait, même entre un PC et sa propre passerelle.

**Diagnostic.** Vérification avec `show vlan brief` et `show interfaces trunk`. Le trunk était configuré sur le port Fa0/4, alors que le câble vers le routeur était branché sur Gi0/1.

**Solution.** Configurer le trunk sur le bon port, Gi0/1. Tout est rentré dans l'ordre.

**À retenir.** Avant de configurer un trunk, vérifier sur quel port le câble est réellement branché.

## 2. Un problème réseau pendant l'installation de pfSense (partie B)

**Symptôme.** L'installation échouait systématiquement, faute d'accès à Internet pour télécharger l'image du système.

**Diagnostic.** Un `ping 8.8.8.8` depuis le terminal de l'installeur a montré que c'était la passerelle NAT de VirtualBox elle-même qui renvoyait une erreur.

**Solution.** Passer l'interface WAN du mode NAT au mode Bridge, directement sur la carte Wi-Fi.

**À retenir.** Un test de ping simple depuis l'installeur permet de savoir si le problème vient de la machine ou du réseau.

## 3. Une règle de blocage sans effet (pfSense)

**Symptôme.** La règle bloquant le ping avait un compteur à 0/0 B. **Cause.** Elle était placée sous « Default allow LAN to any », évaluée en premier. **Solution.** La remonter au-dessus. **À retenir.** Ordre des règles = première correspondance gagnante.

## 4. Le blocage du ping coupait la supervision (pfSense / Zabbix)

**Symptôme.** Alerte « Unavailable by ICMP ping » juste après le blocage de l'ICMP. **Cause probable** (déduite de la chronologie, le journal n'a pas gardé de trace de ces paquets). La règle bloquait aussi le ping de Zabbix vers pfSense. **Solution.** Ajouter au-dessus une règle autorisant l'echo request vers « This Firewall ». L'alerte s'est résolue seule.

## 5. SNMP « timed out » après changement de communauté (Zabbix)

**Symptôme.** Hôte rouge après remplacement de la chaîne communautaire. **Cause.** Valeur de la macro différente de celle de pfSense, et interface de l'hôte encore sur `public`. **Solution.** Interface sur `{$SNMP_COMMUNITY}` et valeur copiée-collée depuis pfSense.

## 6. « Cannot update host » dans Zabbix

**Symptôme.** Erreur « Cannot inherit item with key zabbix[host,snmp,available]… already inherited from template Generic by SNMP ». **Cause.** Deux modèles liés à l'hôte, dont l'un embarque déjà l'autre. **Solution.** Ne garder que « PFSense by SNMP ».

![Erreur Zabbix](img/26-zabbix-erreur-template.jpg)

## 7. Câbles de PC1 et PC2 inversés (Packet Tracer)

**Symptôme.** PC1 (VLAN 20) obtenait une adresse du VLAN 30. **Cause.** Mauvais ports du switch. **Solution.** Recâbler (PC1 sur Fa0/2, PC2 sur Fa0/3) puis `ipconfig /renew`.

## 8. Mauvais modèle de switch (Packet Tracer)

**Symptôme.** « Invalid interface type and number » puis commandes `switchport` rejetées. **Cause.** Le switch initial n'avait pas de ports Fa0/x. **Solution.** Remplacement par un 2960-24TT et recopie de la configuration.

![Erreurs de saisie](img/27-pt-erreurs-cli-switch.jpg)

## 9. Réseau Host-Only et DHCP de la VM Zabbix (VirtualBox)

**Constat.** L'appliance Zabbix prend 192.168.56.104 par DHCP (serveur .100) ; la plage DHCP du réseau Host-Only (.101 à .254) englobe l'adresse de pfSense (.254), et `VBoxManage list dhcpservers` indique « Enabled: No ». pfSense a aussi son propre serveur DHCP sur le LAN (plage .100 à .150), qui recouvre l'adresse .100 de celui de VirtualBox et l'adresse .104 de Zabbix. **À améliorer.** Créer une réservation DHCP pour la VM Zabbix (le tableau « Static Mappings » est vide) et ne garder qu'un serveur DHCP actif. **Résolu dans la version finale.** Le DHCP est désormais fourni par DC01, avec une réservation de 192.168.56.104 pour Zabbix ; seul ce serveur est actif ([partie C](partie-c-windows-server.md)).

![DHCP Host-Only](img/28-vbox-dhcp-host-only.jpg)

## 10. Ping de Zabbix vers Internet sans réponse (non résolu)

**Constat.** Zabbix perd 100 % des pings vers 8.8.8.8 et 1.1.1.1, alors que pfSense atteint 8.8.8.8 et que HTTP vers 1.1.1.1 répond. Une capture de paquets sur le WAN montre des requêtes ICMP sans réponse. **Cause non confirmée**, à investiguer. Ce constat date d'avant la règle de blocage ICMP : depuis, ce ping est bloqué volontairement, et le retester demande de désactiver temporairement la règle.

## 11. Le client ne pouvait pas joindre le domaine : profil réseau de DC01 en « Private » (partie C)

**Symptôme.** Depuis CLIENT01, le DHCP et le DNS fonctionnaient (`dc01.lab.internal` résolu en 192.168.56.10), mais `Test-NetConnection 192.168.56.10 -Port 389` renvoyait `TcpTestSucceeded : False`.

**Diagnostic.** Sur DC01, avec des commandes en lecture seule : services NTDS, DNS, Netlogon et DHCPServer démarrés, port 389 en écoute (`Get-NetTCPConnection`), mais `Get-NetConnectionProfile` affichait `NetworkCategory : Private` au lieu de `DomainAuthenticated`.

**Cause probable.** Après le redémarrage de DC01, la carte a été classée avant que l'Active Directory soit prêt : le pare-feu appliquait le profil « Privé » au lieu du profil « Domaine ».

**Solution.** `Restart-Service NlaSvc -Force` a expiré, mais `Restart-NetAdapter -Name "Ethernet"` a reclassé la carte en `DomainAuthenticated`. Le port 389 a répondu et la jonction au domaine a réussi.

**À retenir.** Quand un service est en écoute mais injoignable, vérifier le profil réseau et le pare-feu de la machine. Le problème pouvait revenir après un redémarrage de DC01 : un réglage du service réseau de Windows (`AlwaysExpectDomainController`) lui demande désormais d'attendre le domaine.

![Port 389 fermé vu du client](img/40-pb-client-ldap-bloque.jpg)

![Profil Private sur DC01](img/41-pb-dc01-profil-private.jpg)

![Profil DomainAuthenticated après correction](img/42-pb-dc01-profil-domainauthenticated.jpg)

## 12. Unités d'organisation « déjà utilisées » (partie C)

**Symptôme.** En relançant la création des OU : « An attempt was made to add an object to the directory with a name that is already in use ». **Cause.** La première exécution avait réussi. **Solution.** Vérifier l'état réel avec `Get-ADOrganizationalUnit` avant de relancer. **À retenir.** Écrire des scripts qui testent l'existence d'un objet avant de le créer (fait dans [`scripts/windows-server/`](../scripts/windows-server/)).

## 13. Fautes de frappe dans les commandes PowerShell (partie C)

**Symptôme.** Commandes rejetées : `Set-NetIPAddress` au lieu de `New-NetIPAddress`, `Install-ADDForest` (S manquant), `Add-DhcpServerLnDC`, `(Name` au lieu de `-Name`, `/gant` au lieu de `/grant` dans `icacls`, `dc01!lab!internal` sur un clavier en disposition anglaise, et des cmdlets PowerShell tapées dans `cmd`. **Cause.** Commandes recopiées à la main, sans presse-papiers partagé avec les VM, et disposition de clavier différente du clavier physique. **À retenir.** Installer les Additions invité de VirtualBox, vérifier la disposition du clavier avant de saisir un mot de passe, et travailler à partir de scripts `.ps1` relus.

## 14. Windows 10 Entreprise n'est plus proposé en évaluation (partie C)

**Symptôme.** La page d'évaluation de Windows 10 Entreprise renvoyait vers l'annonce de fin de support (14 octobre 2025). **Solution.** Utiliser Windows 11 Entreprise en évaluation (90 jours). **Conséquence.** La VM doit avoir EFI, TPM 2.0 et Secure Boot, activés avant le premier démarrage.

## 15. Installation du client Windows 11 (partie C)

- **Carte réseau en NAT** par défaut : le client n'aurait jamais reçu d'adresse de DC01. Passage en réseau privé hôte avant le premier démarrage.
- **« Press any key to boot from CD or DVD »** passé trop vite : « No bootable option ». Réinitialisation de la VM et appui immédiat sur une touche.
- **Compte Microsoft exigé** par l'assistant : l'option « Sign-in options > Domain join instead » crée un compte local, sans compte Microsoft ni Internet.

## 16. Machines virtuelles gelées (partie D)

**Symptôme.** Des machines ne répondaient plus, sans aucune erreur dans leurs journaux. **Diagnostic.** Deux causes, côté PC et non côté machines : la mise en veille du PC, puis la mémoire saturée (plus de 90 %) quand toutes les machines tournaient avec le navigateur. **Solution.** Veille désactivée sur secteur, mémoire de chaque machine revue, CLIENT01 allumé seulement quand il sert. **À retenir.** Une machine virtuelle dépend de la santé de son hôte. Et trop réduire n'est pas mieux : DC01 a eu des coupures avec 3 Go, réglées en passant à 6 Go.

## 17. Horloge en retard de 2 minutes 26 (partie D)

**Symptôme.** Zabbix signale que SRV-DMZ01 n'est pas à l'heure. **Diagnostic.** Comparaison des trois horloges (Zabbix, pfSense, SRV-DMZ01) : seule la dernière dérivait, après un gel de la machine. **Solution.** Resynchronisation, puis vérification toutes les 4 minutes au plus. **À retenir.** Une horloge fausse rend les journaux inutilisables et peut bloquer les codes à usage unique.

## 18. Zabbix sans adresse IP (partie D)

**Symptôme.** La supervision ne démarrait plus : le serveur n'avait pas reçu d'adresse du DHCP de DC01. **Solution.** Adresse fixe. **À retenir.** Le serveur de supervision ne doit pas dépendre d'un service qu'il surveille.

## 19. VPN sans réponse depuis le téléphone (partie D)

**Symptôme.** « Connection Timeout » dans OpenVPN Connect, sans refus de mot de passe. **Diagnostic.** Capture `tcpdump` sur le WAN pendant une minute : 1137 paquets vus, aucun venant du téléphone. Or c'est ce téléphone qui fournissait la connexion Internet du lab : il n'envoie pas le trafic de ses propres applications vers les appareils de son partage. **Solution.** Test refait depuis un PC, réussi. **À retenir.** Avant de toucher à une configuration, prouver que le trafic arrive. Le serveur n'avait aucun défaut.

## 20. Double authentification SSH : code demandé deux fois (partie D)

**Symptôme.** Le premier code était accepté, le second refusé. **Cause.** La ligne du module figurait en double dans la configuration PAM, et un code ne sert qu'une fois. Le délai de connexion de 30 secondes était aussi trop court pour saisir la clé et le code. **Solution.** Doublon supprimé, délai porté à 60 secondes. **À retenir.** Garder une session de secours ouverte pendant toute modification de l'accès SSH.

## 21. La base de données de Zabbix ne démarrait plus (partie D)

**Symptôme.** « Database error » dans Zabbix. **Diagnostic.** MySQL croyait qu'un autre processus utilisait son fichier : un arrêt brutal avait laissé des fichiers de verrou. Mémoire, disque et mises à jour ont été écartés un par un. **Solution.** Vérifier qu'aucun processus MySQL ne tourne, supprimer les verrous, redémarrer. Données intactes. **À retenir.** Toujours arrêter proprement une machine qui héberge une base de données.

## 22. Un filtrage réseau qui coupait le DNS (partie D)

**Symptôme.** Le serveur Zabbix ne résolvait plus aucun nom, alors que DC01 répondait au ping. **Cause.** Le filtrage UDP ajouté pour durcir le serveur n'autorisait que les réponses d'un DNS public, pas celles de DC01 et de pfSense. **Solution.** Autoriser ces deux adresses, puis enregistrer les règles. **À retenir.** Après un durcissement, retester les fonctions de base et pas seulement ce qu'on voulait bloquer.

## 23. Ansible et un Python trop ancien (partie D)

**Symptôme.** Rocky Linux 8 fournit Python 3.6, que la version d'Ansible utilisée ne sait plus piloter. **Solution.** Installer Python 3.12 à côté, l'indiquer dans l'inventaire, et remplacer le module `dnf` par un simple contrôle `rpm -q`.

## 24. SNMPv3 muet après la mise à jour de pfSense (partie D)

**Symptôme.** Plus de données après le passage en 2.9.2. **Cause.** L'identifiant SNMPv3 de pfSense avait changé, et Zabbix gardait l'ancien en mémoire. **Solution.** Vider le cache SNMPv3 de Zabbix.

## 25. Disque plein à cause des instantanés (partie D)

**Symptôme.** Impossible de créer un nouvel instantané : disque externe plein. **Cause.** Environ 65 instantanés accumulés. **Solution.** N'en garder qu'un par machine : 182 Go libérés. **À retenir.** Un instantané est un point de retour temporaire, pas une sauvegarde. Les prendre machine éteinte et supprimer les anciens au fur et à mesure.

## 26. Le disque de pfSense se décroche (partie E)

**Symptôme.** pfSense ne répond plus. Sa console affiche `Command timeout`, puis « Pool 'pfSense' has encountered an uncorrectable I/O failure ». **Cause.** Toutes les machines partagent un disque externe. Pendant l'import d'une grosse machine virtuelle, il répondait trop lentement et pfSense a cru son disque perdu. **Solution.** Délai d'attente du disque porté à 180 secondes (`kern.cam.ada.default_timeout`), puis redémarrage. Même réglage sur WAZUH01. **À retenir.** Ne pas lancer de grosse copie pendant que les machines travaillent sur le même disque.

![Console pfSense : le disque ne répond plus](img/97-pfsense-disque-decroche.jpg)

## 27. Wazuh reçoit les journaux de pfSense sans les comprendre (partie E)

**Symptôme.** pfSense envoie ses journaux, mais aucune alerte n'apparaît. **Cause.** Les lignes arrivent sans nom de machine (`filterlog[1234]: …`), un format que la lecture prévue par Wazuh n'attend pas. **Solution.** Un décodeur et trois règles écrits pour ce format ([`configs/wazuh/`](../configs/wazuh/)). **Vérification.** Sept connexions bloquées par pfSense, sept alertes dans Wazuh.

## 28. Un blocage annoncé mais jamais appliqué (partie E)

**Symptôme.** Wazuh détecte la force brute et lance le blocage, mais la machine de test peut encore essayer des mots de passe. **Diagnostic.** Le journal `active-responses.log` donne la réponse : « The iptables file 'iptables' is not accessible ». L'outil n'est pas installé d'origine sur Amazon Linux 2023. **Solution.** `sudo dnf install -y iptables`, puis nouveau test complet : règle posée à 13:03:09, retirée à 13:13:10.

![Journal de Wazuh : échec à 12:24, blocage réussi à 13:03](img/95-wazuh01-journal-riposte.png)

**À retenir.** Une connexion qui semble figée ne prouve pas un blocage. La preuve, c'est la règle du pare-feu.

## 29. Suricata refuse de s'installer (partie E)

**Symptôme.** L'installation du paquet Suricata sur pfSense échoue à chaque fois, sur le téléchargement d'une dépendance (« Failed to fetch »). **Diagnostic.** Deux causes cumulées : pfSense n'avait plus de serveur DNS valide (aucun nom ne se résolvait), et son interface Internet, en pont sur le Wi-Fi, ne tenait pas un téléchargement de cette taille. **Solution.** Ajouter un DNS (`8.8.8.8`) et le préférer au DNS local ; le temps de l'installation, basculer l'interface Internet de pfSense en mode NAT, puis la remettre en pont une fois Suricata installé. **À retenir.** Avant d'accuser un paquet, vérifier que la machine résout les noms et sait vraiment télécharger.

## 30. Les alertes de Suricata n'arrivaient pas dans Wazuh (partie E)

**Symptôme.** Suricata détecte bien du trafic, mais rien n'apparaît dans Wazuh. **Diagnostic.** pfSense n'envoyait en syslog que les événements du pare-feu ; les alertes de Suricata n'étaient pas transmises. **Solution.** Passer l'envoi syslog de pfSense sur « Everything », puis écrire un décodeur et des règles pour lire le format des alertes de Suricata. **Deuxième point.** Les règles livrées avec Suricata visent surtout les attaques venues d'Internet : un scan interne passait sous leur radar. Une règle propre au lab, qui compte les connexions vers des ports différents, a été ajoutée pour le détecter. **À retenir.** Une sonde qui « voit » le trafic ne sert à rien tant que ses alertes ne remontent pas et qu'aucune règle ne correspond à ce qu'on cherche.

## 31. Des graphiques Zabbix vides (partie B)

**Symptôme.** Les graphiques de trafic du tableau de bord restent vides, alors que pfSense répond et que ses mesures arrivent. **Diagnostic.** Le graphique cherche une mesure par son nom, `Interface [em0(WAN)]`. Dans Zabbix, elle s'appelle maintenant `Interface [em0()]`. **Cause probable.** Le nom de l'interface n'est plus transmis depuis la mise à jour de pfSense ou le passage en SNMPv3. **Solution.** Un nouveau [tableau de bord](tests-et-supervision.md#le-tableau-de-bord), avec les noms actuels. **À retenir.** Un graphique vide ne veut pas dire que la mesure manque : vérifier d'abord les dernières données reçues.

## Autres points des premières parties

- **Ctrl+Alt+Suppr** est intercepté par le PC hôte : utiliser le menu VirtualBox Entrée > Clavier > Insérer Ctrl-Alt-Suppr.
- **Écran noir** après le renommage de DC01 : une réinitialisation de la VM a suffi.
- **VM « Avortée »** après l'arrêt du PC : relancer avec « Démarrer », sans restaurer d'instantané (ce qui annulerait le travail fait depuis).

## Aller plus loin

Le déroulé détaillé des parties A à C, avec toutes les captures, se trouve dans le [rapport PDF](../rapport/rapport-homelab-final.pdf).
