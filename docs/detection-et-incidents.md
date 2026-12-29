# Détection et incidents

**Navigation :** [Accueil](../README.md) · [Partie A](partie-a-vlan.md) · [Partie B](partie-b-pfsense-zabbix.md) · [Partie C](partie-c-windows-server.md) · [Partie D](partie-d-securite-exploitation.md) · [Partie E](partie-e-siem-wazuh.md) · Détection et incidents · [Adressage](plan-adressage.md) · [Règles pfSense](regles-pfsense.md) · [Tests](tests-et-supervision.md) · [Problèmes résolus](problemes-resolus.md) · [Étapes](feuille-de-route.md)

> **En bref** : bloquer ne suffit pas, il faut aussi **être prévenu**. Cette page présente les alertes du lab, leur temps de détection mesuré, le tri des fausses alertes et les incidents traités. Ces alertes viennent de **Zabbix** ; l'intrusion simulée et le blocage automatique avec le SIEM **Wazuh** sont dans la [partie E](partie-e-siem-wazuh.md).

Tous les tests ont été faits **sur mes propres machines**, dans le réseau isolé du lab.

## D'où viennent les informations

| Source | Ce qu'elle apporte |
|---|---|
| Agents Zabbix (DC01, CLIENT01, SRV-DMZ01, ADMIN01) | Disponibilité, services, disque, mémoire, processeur |
| Journal Sécurité de Windows | Comptes verrouillés, échecs de connexion, ajout à un groupe sensible |
| Microsoft Defender | Fichiers malveillants détectés |
| Sysmon (DC01) | Programmes lancés, fichiers créés, requêtes DNS |
| Journaux de pfSense, envoyés à Zabbix | Connexions bloquées entre les zones |
| Journal de SRV-DMZ01 | Échecs SSH et `sudo` |

## Matrice de détection

Chaque alerte est reliée à une technique du référentiel [MITRE ATT&CK](https://attack.mitre.org/), utilisé par les équipes de sécurité pour nommer les attaques.

| Ce qui est simulé | Technique | Gravité | Temps de détection |
|---|---|---|---|
| Scan de ports de la DMZ vers le LAN | T1046 | High | 1 min 17 s |
| Série de connexions SSH refusées | T1110.001 | High | Non mesuré précisément |
| Compte Windows verrouillé après 5 échecs | T1110 | Average | 42 s |
| Fichier de test antivirus (EICAR) | T1204.002 | High | 21 s (sur CLIENT01) |
| Service DNS arrêté sur DC01 | T1489 | Average | 1 à 2 min |
| Mot de passe `sudo` refusé | T1548.003 | Warning | Non mesuré |
| Commande lancée depuis PowerShell | T1059.001 | Visible dans Sysmon, sans alerte | — |
| SSH de la DMZ vers le LAN | T1021.004 | Bloqué par pfSense | — |

**Les quatre alertes de gravité « High » se sont ouvertes puis refermées** une fois le problème terminé. La plus ancienne, qui restait bloquée, avait été fermée à la main ; les réglages ont ensuite été corrigés et les trois autres se sont fermées seules :

![Historique Zabbix : quatre alertes résolues](img/81-zabbix-alertes-resolues.png)

## Trois exemples

### Un scan venu de la DMZ

Depuis SRV-DMZ01, une boucle de 30 tentatives de connexion vise DC01. pfSense les bloque toutes, et Zabbix lève l'alerte « scan probable ».

![Déclencheur Zabbix : 20 tentatives bloquées en 2 minutes](img/83-zabbix-declencheur-scan.png)

La règle ne compte que les **nouvelles** connexions TCP bloquées, sur le LAN et la DMZ : au moins 20 en 2 minutes. Elle se referme après 10 minutes de calme.

### Une série d'échecs SSH

Six connexions avec des comptes qui n'existent pas, toutes refusées, puis l'alerte :

![Six connexions SSH refusées](img/79-ssh-tentatives-refusees.png)

![Alerte Zabbix : série d'échecs SSH](img/80-zabbix-alerte-ssh.png)

### Un fichier de test antivirus

EICAR est un fichier **inoffensif** reconnu par tous les antivirus, fait pour tester la chaîne d'alerte. Defender le bloque et Zabbix prévient :

![Defender signale le fichier de test](img/77-defender-fichier-de-test.jpg)

![Alerte Zabbix : menace détectée par Defender](img/78-zabbix-alerte-defender.jpg)

## Voir ce qui se passe sur DC01 avec Sysmon

Sysmon garde la trace des programmes lancés : lequel, par qui, depuis où. Ici, l'ouverture du Bloc-notes par l'administrateur du lab :

![Événement Sysmon : création d'un processus](img/82-sysmon-processus-cree.png)

## Lire le trafic avec Wireshark

**Une connexion en HTTP laisse voir le mot de passe.** Test fait avec un faux compte et un faux mot de passe ; le jeton de session est masqué.

![Wireshark : mot de passe de test lisible en HTTP](img/68-wireshark-mot-de-passe-http.png)

**Le même exercice en SNMPv3 ne montre qu'un contenu chiffré** : voir la [partie D](partie-d-securite-exploitation.md#4-supervision-chiffrée-snmpv3). C'est la différence entre un protocole en clair et un protocole protégé.

## Trier les fausses alertes

Une alerte qui se trompe souvent finit par être ignorée. Trois réglages ont été revus :

| Problème | Cause | Correction |
|---|---|---|
| Alerte « connexions bloquées » à chaque réveil des machines | Elle comptait aussi les fins d'anciennes connexions et les demandes DHCP | Ne compter que les nouvelles connexions TCP, seuil relevé à 20 en 2 minutes. Vérifié : aucune fausse alerte après un redémarrage |
| Alertes qui ne se fermaient jamais | La condition n'était recalculée qu'à l'arrivée d'un nouvel événement | Condition de retour à la normale après une période sans événement |
| « Serveur DHCP arrêté » sur pfSense, en permanence | Le DHCP est fourni par DC01, pas par pfSense | Contrôle désactivé pour pfSense, avec la raison notée |

**Une alerte peut aussi arriver en retard.** Le 30 décembre à 00:18, Zabbix signale un ajout au groupe Domain Admins. L'événement date en fait du 28 décembre à 10:51 : c'est le test de la [partie E](partie-e-siem-wazuh.md#création-dun-compte-administrateur). DC01 n'était plus relié à Zabbix à ce moment-là, et ses journaux ont été lus à la reconnexion. Avant de réagir, comparer l'heure de l'événement et l'heure de réception.

## Incidents simulés

Chaque exercice a donné lieu à une fiche : détection, chronologie, impact, actions, cause, leçon.

| Exercice | Détection | Retour à la normale | Leçon retenue |
|---|---|---|---|
| Perte du contrôleur de domaine | 3 min 50 | Environ 16 min | Un seul contrôleur est un point unique de panne ; le DNS de secours a gardé la supervision en marche |
| Compte verrouillé | 42 s | Débloqué à la main | L'événement 4740 indique la machine d'origine des échecs |
| Service DNS arrêté | 1 à 2 min | Service relancé | L'icône « pas d'Internet » ne prouve pas une panne réseau : tester avant d'agir |
| Fichier de test EICAR | 21 s | Alerte fermée seule | DC01 n'avait pas cette alerte : elle a été ajoutée |
| Scan de la DMZ vers le LAN | Aucune alerte au premier essai, 1 min 17 s après correction | Alerte fermée seule | Le pare-feu bloquait déjà, mais personne n'était prévenu |
| Mots de passe SSH essayés depuis l'intérieur | Moins de 2 s après le 8e échec (Wazuh) | Blocage retiré seul après 10 minutes | Une alerte ne suffit pas : vérifier que le blocage est vraiment posé ([fiche](partie-e-siem-wazuh.md#fiche-dincident)) |
| Disque presque plein | 6 min | 34 s après nettoyage | Le déclencheur attend 5 minutes pour ignorer les pics passagers |

## Incidents réels

Pannes non prévues, survenues pendant la construction du lab. Les diagnostics complets sont dans [Problèmes résolus](problemes-resolus.md).

| Incident | Cause trouvée | Correction |
|---|---|---|
| Machines virtuelles gelées | Mise en veille du PC, puis mémoire saturée | Veille désactivée sur secteur, mémoire des machines revue |
| Horloge de SRV-DMZ01 en retard de 2 min 26 s | Machine gelée par la veille du PC | Vérification de l'heure toutes les 4 minutes au plus |
| VPN sans réponse depuis le téléphone | Le téléphone fournissait lui-même la connexion | Prouvé par une capture réseau, test refait depuis un autre poste |
| Base de données de Zabbix arrêtée | Fichiers de verrou laissés par un arrêt brutal | Verrous vérifiés puis supprimés, données intactes |

## Limites

- Zabbix est un outil de supervision, pas un SIEM : il compte des événements, mais ne relie pas plusieurs sources entre elles. Un SIEM a été ajouté ensuite : voir la [partie E](partie-e-siem-wazuh.md).
- Le compte verrouillé reste verrouillé même quand l'alerte se ferme : l'alerte signale l'événement, pas l'état du compte.
- Zabbix ne voit que les connexions bloquées, pas le trafic autorisé. Une sonde réseau Suricata a été ajoutée ensuite sur le LAN, en mode alerte seulement ; la DMZ n'est pas couverte (voir la [partie E](partie-e-siem-wazuh.md#la-sonde-réseau-suricata)).
