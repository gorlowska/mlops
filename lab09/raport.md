# Lab 9: raport

## Exercise 1

![Repozytorium arxiv-search z obrazem v1](screens/ex1_ecr.png)

**Dlaczego nowy tag dla każdego wydania zamiast nadpisywania `latest`?**
Tag `v1` zawsze wskazuje ten sam obraz. Przy `latest` każde nowe wdrożenie, nawet takie, które zmienia tylko zmienną środowiskową, pobierze obraz, który akurat ma tag `latest`, czyli może to być nowszy kod. Żeby wrócić do poprzedniej wersji, wystarczy wdrożyć task definition z obrazem `v1`. Po nadpisaniu `latest` starego obrazu nie da się już wskazać tagiem.

## Exercise 2

Task definition z zakładki JSON:

```json
{
  "taskDefinitionArn": "arn:aws:ecs:us-east-1:844468955316:task-definition/arxiv-search:1",
  "containerDefinitions": [
    {
      "name": "app",
      "image": "844468955316.dkr.ecr.us-east-1.amazonaws.com/arxiv-search:v1",
      "cpu": 0,
      "portMappings": [
        {
          "containerPort": 8000,
          "hostPort": 8000,
          "protocol": "tcp",
          "name": "app-8000-tcp",
          "appProtocol": "http"
        }
      ],
      "essential": true,
      "environment": [
        {
          "name": "INDEX_URI",
          "value": "s3://arxiv-search-index-844468955316/index/index.parquet"
        }
      ],
      "environmentFiles": [],
      "mountPoints": [],
      "volumesFrom": [],
      "ulimits": [],
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/arxiv-search",
          "awslogs-create-group": "true",
          "awslogs-region": "us-east-1",
          "awslogs-stream-prefix": "ecs"
        },
        "secretOptions": []
      },
      "systemControls": []
    }
  ],
  "family": "arxiv-search",
  "taskRoleArn": "arn:aws:iam::844468955316:role/LabRole",
  "executionRoleArn": "arn:aws:iam::844468955316:role/LabRole",
  "networkMode": "awsvpc",
  "revision": 1,
  "volumes": [],
  "status": "ACTIVE",
  "requiresAttributes": [
    {
      "name": "com.amazonaws.ecs.capability.logging-driver.awslogs"
    },
    {
      "name": "ecs.capability.execution-role-awslogs"
    },
    {
      "name": "com.amazonaws.ecs.capability.ecr-auth"
    },
    {
      "name": "com.amazonaws.ecs.capability.docker-remote-api.1.19"
    },
    {
      "name": "com.amazonaws.ecs.capability.task-iam-role"
    },
    {
      "name": "ecs.capability.execution-role-ecr-pull"
    },
    {
      "name": "com.amazonaws.ecs.capability.docker-remote-api.1.18"
    },
    {
      "name": "ecs.capability.task-eni"
    },
    {
      "name": "com.amazonaws.ecs.capability.docker-remote-api.1.29"
    }
  ],
  "placementConstraints": [],
  "compatibilities": [
    "EC2",
    "FARGATE",
    "MANAGED_INSTANCES"
  ],
  "runtimePlatform": {
    "cpuArchitecture": "X86_64",
    "operatingSystemFamily": "LINUX"
  },
  "requiresCompatibilities": [
    "FARGATE"
  ],
  "cpu": "512",
  "memory": "1024",
  "registeredAt": "2026-12-12T11:48:10.218Z",
  "registeredBy": "arn:aws:sts:...",
  "enableFaultInjection": false,
  "tags": []
}
```

**Którą rolą ECS pobiera obraz, a którą nasz kod pobiera indeks?**
Obraz z ECR pobiera ECS rolą task execution role (`executionRoleArn`). Indeks z S3 pobiera kod aplikacji (boto3) rolą task role (`taskRoleArn`). W Learner Lab obie to `LabRole`.

**Co się stanie z taskiem, którego task role nie może czytać bucketu?**
Kontener wystartuje, ale pobieranie indeksu z S3 skończy się błędem braku dostępu i aplikacja nie uruchomi się do końca. `/health` nie będzie odpowiadać, więc ECS będzie zatrzymywał taki task i uruchamiał nowy z tym samym błędem. Ostatecznie wdrożenie się nie uda.

## Exercise 3

![Resource map VPC arxiv-search-vpc](screens/ex3_resource_map.png)

**Który ruch aplikacji przechodzi przez NAT Gateway?**
Ruch wychodzący tasków do internetu: pobranie obrazu z ECR, modelu z Hugging Face Hub i indeksu z S3 oraz wysyłanie logów do CloudWatch. Ruch użytkowników przechodzi przez internet gateway i load balancer, nie przez NAT.

**Co powstrzymuje kogoś, kto zna prywatny adres IP taska?**
1. Brak trasy z internetu do prywatnej podsieci. Task ma tylko prywatny adres, a NAT przepuszcza wyłącznie połączenia otwarte przez task.
2. Security group `arxiv-search-tasks` wpuszcza tylko TCP 8000 z security group `arxiv-search-alb`.

## Exercise 4

![Target group z dwoma zdrowymi targetami](screens/ex4_targets_healthy.png)

Wyszukiwanie przez load balancer:

```text
$ curl "$ALB/search?q=speculative+decoding&k=3"
{"took_ms":64.99,"results":[{"id":"2610.08678","title":"Secure Speculative Decoding for Large Language Models","url":"https://arxiv.org/abs/2610.08678","published":"2026-10","categories":"cs.CR cs.AI cs.LG","score":0.6472},{"id":"2602.13836","title":"Speculative Decoding with a Speculative Vocabulary","url":"https://arxiv.org/abs/2602.13836","published":"2026-02","categories":"cs.CL","score":0.6292},{"id":"2608.08721","title":"LibraSpec: Dynamic Diffusion-Based Speculative Decoding via Marginal-Gain-Driven Optimization","url":"https://arxiv.org/abs/2608.08721","published":"2026-08","categories":"cs.CL cs.AI","score":0.5821}]}
$ curl "$ALB/version"
{"version":"v1","model":"minishlab/blink-8M@593ed556","papers":76661,"index_built_at":"2026-12-12T11:25:53Z"}
```

Czasy startu (z logów `startup`):

| Gdzie | `model_seconds` | `index_seconds` |
|---|---|---|
| laptop (kontener, 0.5 CPU, 1 GB) | 3.41 | 6.61 |
| Fargate, task 1 | 1.01 | 4.5 |
| Fargate, task 2 | 1.19 | 4.3 |

W AWS start był szybszy niż na laptopie: model ok. 1.1 s zamiast 3.4 s, indeks ok. 4.4 s zamiast 6.6 s.

**Co by się stało z taskiem, który startuje 70 s, przy grace period 0?**
Health checki byłyby liczone od początku. Po 3 nieudanych sprawdzeniach co 15 s (ok. 45 s) task byłby uznany za niezdrowy, więc ECS zatrzymałby go przed końcem startu i uruchomił nowy. Ten skończyłby tak samo, więc serwis nigdy nie miałby zdrowych tasków.

## Exercise 5

![Wykresy Locusta](screens/ex5_locust_charts.png)

![Wykres CloudWatch: HealthyHostCount, CPUUtilization i p95 TargetResponseTime](screens/ex5_cloudwatch.png)

Przewidywanie: 20 użytkowników to ok. 18 zapytań/s, a jeden task przy 50% CPU obsługuje ok. 3 zapytania/s. Potrzeba więc 6 tasków, ale polityka zatrzyma się na maksimum 4.

**Ile tasków działało przy 20 użytkownikach i po jakim czasie pojawiły się nowe zdrowe taski?**
Serwis doszedł do 4 tasków, tak jak w przewidywaniu. Test zaczął się od 1 taska, bo wcześniej, przy braku ruchu, serwis zmniejszył się z 2 do 1. Od startu 20 użytkowników (13:44) 2. task był zdrowy po ok. 6 min (13:50), a 3. i 4. po ok. 8 min (13:52).

**Jakie były p95 z Locusta, ALB i aplikacji? Kolejność i różnice.**

| | 1 task | 4 taski |
|---|---|---|
| Locust | 2600 ms | ok. 400-1000 ms |
| ALB | ok. 2.5-2.8 s | ok. 0.3-0.5 s |
| aplikacja | 2.4-2.8 s | ok. 220 ms |

Locust > ALB > aplikacja. Locust mierzy też drogę przez internet do `us-east-1`, ALB czas czekania w kolejce na tasku, a aplikacja tylko samo wyszukiwanie.

**Dlaczego scale-in czeka dłużej niż scale-out?**
Za mało tasków od razu spowalnia odpowiedzi, a nowy task potrzebuje kilku minut na start. Dlatego serwis szybko się powiększa, a zmniejsza dopiero po ok. 15 min niskiego CPU, żeby nie usuwać tasków między skokami ruchu.


## Cleanup

```text
aws ecs list-clusters --query "clusterArns"
aws elbv2 describe-load-balancers --query "LoadBalancers[].LoadBalancerName"
aws ec2 describe-nat-gateways --filter Name=state,Values=pending,available --query "NatGateways[].NatGatewayId"
aws ec2 describe-addresses --query "Addresses[].PublicIp"
aws ecr describe-repositories --query "repositories[].repositoryName"
aws s3api list-buckets --query "Buckets[?starts_with(Name, 'arxiv-search')].Name"
aws logs describe-log-groups --log-group-name-prefix /ecs/arxiv-search --query "logGroups[].logGroupName"
[]
[]
[]
[]
[]
[]
[]
```
