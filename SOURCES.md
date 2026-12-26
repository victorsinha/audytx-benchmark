# Sources

Every repository in `corpus/`, with the exact commit it was copied from. Files are copied unchanged.

This page is generated from [sources.json](sources.json) by [scripts/update_corpus.py](scripts/update_corpus.py), so don't edit it by hand.

"Files left out" counts everything in the upstream repo that isn't AWS Terraform, CloudFormation, a file the Terraform loads, or a license. A dash means none.

## Vulnerable Terraform

| Folder | Upstream | Commit | License | Terraform files | CloudFormation files | Files left out |
|---|---|---|---|---:|---:|---:|
| `terragoat` | [bridgecrewio/terragoat](https://github.com/bridgecrewio/terragoat) | [`729f8da62c`](https://github.com/bridgecrewio/terragoat/tree/729f8da62c6a85ce4af5ad3d123de97776d954c4) (2023-04-27) | [Apache-2.0](corpus/terragoat/LICENSE) | 14 | – | 57 |
| `sadcloud` | [nccgroup/sadcloud](https://github.com/nccgroup/sadcloud) | [`f538652921`](https://github.com/nccgroup/sadcloud/tree/f538652921a7f3e8e25c0afaecad2d4382f8b21e) (2021-07-09) | [AGPL-3.0](corpus/sadcloud/LICENSE) | 73 | 2 | 6 |
| `kaimonkey` | [tenable/KaiMonkey](https://github.com/tenable/KaiMonkey) | [`3feb0bf1a5`](https://github.com/tenable/KaiMonkey/tree/3feb0bf1a5ab81a79f225407a5ed16db3acd59a4) (2023-12-18) | [Apache-2.0](corpus/kaimonkey/LICENSE) | 16 | 83 | 86 |
| `iam-vulnerable` | [BishopFox/iam-vulnerable](https://github.com/BishopFox/iam-vulnerable) | [`0f298666f9`](https://github.com/BishopFox/iam-vulnerable/tree/0f298666f9b7cfa01488b86912afdb211773188a) (2025-09-11) | [MIT](corpus/iam-vulnerable/LICENSE) | 59 | – | 14 |
| `cloudfoxable` | [BishopFox/cloudfoxable](https://github.com/BishopFox/cloudfoxable) | [`fc49b7f637`](https://github.com/BishopFox/cloudfoxable/tree/fc49b7f637268031515ced9fee4b643d3e68db67) (2026-05-01) | [MIT](corpus/cloudfoxable/LICENSE) | 77 | – | 2412 |
| `cloudgoat` | [RhinoSecurityLabs/cloudgoat](https://github.com/RhinoSecurityLabs/cloudgoat) | [`8b0895b6e8`](https://github.com/RhinoSecurityLabs/cloudgoat/tree/8b0895b6e849f9c6cd8fa30e885bc81927b1d5cc) (2026-11-19) | [BSD-3-Clause](corpus/cloudgoat/LICENSE) | 253 | – | 1696 |
| `awsgoat` | [ine-labs/AWSGoat](https://github.com/ine-labs/AWSGoat) | [`0ca9678211`](https://github.com/ine-labs/AWSGoat/tree/0ca9678211403d94bf42b53c6d575f2c59c89270) (2026-11-04) | [MIT](corpus/awsgoat/LICENSE) | 2 | – | 431 |
| `terraformgoat` | [HXSecurity/TerraformGoat](https://github.com/HXSecurity/TerraformGoat) | [`0d436fa553`](https://github.com/HXSecurity/TerraformGoat/tree/0d436fa553e56c548bfc51fd973660ece82d5b61) (2022-11-30) | [Apache-2.0](corpus/terraformgoat/LICENSE) | 55 | – | 515 |
| `pathfinding-labs` | [DataDog/pathfinding-labs](https://github.com/DataDog/pathfinding-labs) | [`7c43b5f1ba`](https://github.com/DataDog/pathfinding-labs/tree/7c43b5f1ba02a2aaf33d7b2b96cac9bed368859a) (2026-12-22) | [Apache-2.0](corpus/pathfinding-labs/LICENSE) | 457 | 2 | 4841 |
| `stratus-red-team` | [DataDog/stratus-red-team](https://github.com/DataDog/stratus-red-team) | [`2b63bed6d0`](https://github.com/DataDog/stratus-red-team/tree/2b63bed6d0d976b03e5124011ac9d53a9e6ecdf2) (2026-12-14) | [Apache-2.0](corpus/stratus-red-team/LICENSE) | 44 | – | 496 |
| `hazprone` | [stafordtituss/HazProne](https://github.com/stafordtituss/HazProne) | [`5a82b61368`](https://github.com/stafordtituss/HazProne/tree/5a82b61368ebffe2bc53a8c81d75f69644b9e6e0) (2022-07-15) | [BSD-3-Clause](corpus/hazprone/LICENSE) | 4 | – | 29 |
| `terrafail` | [drata-compliance-as-code/terrafail](https://github.com/drata-compliance-as-code/terrafail) | [`fc1dc99bdd`](https://github.com/drata-compliance-as-code/terrafail/tree/fc1dc99bddbd15ccf3bc3cbf7ceb906c1e2f80de) (2025-03-19) | [Apache-2.0](corpus/terrafail/LICENSE) | 34 | – | 70 |
| `terrabuck` | [SymbioticSec/terrabuck](https://github.com/SymbioticSec/terrabuck) | [`2a41ecf247`](https://github.com/SymbioticSec/terrabuck/tree/2a41ecf247b47d72c94f08b9f7260a5b6b77c395) (2025-10-02) | [MIT](corpus/terrabuck/LICENSE) | 45 | 18 | 502 |
| `gnawlab` | [beaver-dam-community/gnawlab](https://github.com/beaver-dam-community/gnawlab) | [`5d6627f4b8`](https://github.com/beaver-dam-community/gnawlab/tree/5d6627f4b8f0e761922747f49463bcd1a6014aab) (2026-09-13) | [Apache-2.0](corpus/gnawlab/LICENSE) | 163 | 1 | 183 |
| `aws-security-agent-demo` | [aws-samples/sample-security-agent-demo](https://github.com/aws-samples/sample-security-agent-demo) | [`18857701db`](https://github.com/aws-samples/sample-security-agent-demo/tree/18857701db8c217393bc4744f6c2a5e0c30997e5) (2026-09-08) | [MIT-0](corpus/aws-security-agent-demo/LICENSE) | 10 | – | 25 |
| `wrongsecrets` | [OWASP/wrongsecrets](https://github.com/OWASP/wrongsecrets) | [`c32014bc4b`](https://github.com/OWASP/wrongsecrets/tree/c32014bc4b589b591bc89235bd6e450bc2111b1d) (2026-12-25) | [AGPL-3.0](corpus/wrongsecrets/LICENSE) | 21 | – | 2395 |
| `periscope-eks-antipatterns` | [gnana997/periscope-demo-eks-antipatterns](https://github.com/gnana997/periscope-demo-eks-antipatterns) | [`7bf9c9aa9b`](https://github.com/gnana997/periscope-demo-eks-antipatterns/tree/7bf9c9aa9b8970c696b43c0ab7c9e18be68b2ff2) (2026-05-16) | [Apache-2.0](corpus/periscope-eks-antipatterns/LICENSE) | 22 | – | 17 |

## Vulnerable CloudFormation

| Folder | Upstream | Commit | License | Terraform files | CloudFormation files | Files left out |
|---|---|---|---|---:|---:|---:|
| `cfn-nag-examples` | [stelligent/cfn_nag_examples](https://github.com/stelligent/cfn_nag_examples) | [`438b4f739b`](https://github.com/stelligent/cfn_nag_examples/tree/438b4f739b17a05b9c27803eaf5fae0b03badfc7) (2020-01-07) | [MIT](corpus/cfn-nag-examples/LICENSE.md) | – | 4 | 1 |
| `aws-sample-vulnerable-app` | [aws-samples/sample-vulnerable-app-for-security-and-devops-agents](https://github.com/aws-samples/sample-vulnerable-app-for-security-and-devops-agents) | [`953ba82cb4`](https://github.com/aws-samples/sample-vulnerable-app-for-security-and-devops-agents/tree/953ba82cb405fedc60fa99239c312673dd8c014c) (2026-08-18) | [MIT-0](corpus/aws-sample-vulnerable-app/LICENSE) | – | 1 | 17 |
| `dvsa` | [OWASP/DVSA](https://github.com/OWASP/DVSA) | [`c04e0a536a`](https://github.com/OWASP/DVSA/tree/c04e0a536ac54db8f732144be92b5f208169f8c4) (2023-09-12) | [GPL-3.0](corpus/dvsa/LICENSE) | – | 1 | 168 |
| `serverless-goat` | [OWASP/serverless-goat](https://github.com/OWASP/serverless-goat) | [`39410bc3df`](https://github.com/OWASP/serverless-goat/tree/39410bc3df8963d6544f98b50e8738ce3de1a188) (2019-05-27) | [AGPL-3.0](corpus/serverless-goat/LICENSE) | – | 1 | 69 |
| `fortify-iac-samples` | [fortify-presales/iac-samples](https://github.com/fortify-presales/iac-samples) | [`a8b58e20dc`](https://github.com/fortify-presales/iac-samples/tree/a8b58e20dc39d57ea49ff341c7ead4e748751e5a) (2025-06-05) | [MIT](corpus/fortify-iac-samples/LICENSE) | 6 | 2 | 19 |
| `hpinfrastructure` | [dacman28/hpinfrastructure](https://github.com/dacman28/hpinfrastructure) | [`8d30d5ce12`](https://github.com/dacman28/hpinfrastructure/tree/8d30d5ce120fabc56acdfba12e4a28878bd61bfa) (2026-02-15) | [MIT](corpus/hpinfrastructure/LICENSE) | – | 1 | 1 |

## Vulnerable and fixed versions side by side

| Folder | Upstream | Commit | License | Terraform files | CloudFormation files | Files left out |
|---|---|---|---|---:|---:|---:|
| `cloud-security-before-after` | [t4lh8/cloud-security-before-after](https://github.com/t4lh8/cloud-security-before-after) | [`ff8a86093f`](https://github.com/t4lh8/cloud-security-before-after/tree/ff8a86093f1984fa959cf209b55d56688c85d3c3) (2026-10-09) | [MIT](corpus/cloud-security-before-after/LICENSE) | 6 | – | 6 |
| `aws-vulnerable-to-secure-architecture` | [vallabh-13/aws-vulnerable-to-secure-architecture](https://github.com/vallabh-13/aws-vulnerable-to-secure-architecture) | [`110a3f359a`](https://github.com/vallabh-13/aws-vulnerable-to-secure-architecture/tree/110a3f359aaed51acaf09cee016098db56830c4f) (2025-10-28) | [Apache-2.0](corpus/aws-vulnerable-to-secure-architecture/LICENSE) | 55 | – | 5 |
| `cloud-defense-lab` | [NirvikAILabs/cloud-defense-lab](https://github.com/NirvikAILabs/cloud-defense-lab) | [`cbb4963595`](https://github.com/NirvikAILabs/cloud-defense-lab/tree/cbb4963595886a545a0372717eb310c29f7002b9) (2026-10-21) | [MIT](corpus/cloud-defense-lab/LICENSE) | 12 | – | 4 |
| `aws-security-best-practices` | [sharanch/aws-security-best-practices](https://github.com/sharanch/aws-security-best-practices) | [`af5b202fa8`](https://github.com/sharanch/aws-security-best-practices/tree/af5b202fa800bea183a6bc4ed30c0f89ac99eb7b) (2026-03-22) | [MIT](corpus/aws-security-best-practices/LICENSE) | 22 | – | 49 |
| `regresso` | [gabrielpav/regresso](https://github.com/gabrielpav/regresso) | [`c9fad1dae0`](https://github.com/gabrielpav/regresso/tree/c9fad1dae025528599ffd8fde82e212241e7c0a9) (2026-04-20) | [MIT](corpus/regresso/LICENSE) | 37 | – | 28 |
| `agent-inject` | [keirendev/agent-inject](https://github.com/keirendev/agent-inject) | [`a636026f1f`](https://github.com/keirendev/agent-inject/tree/a636026f1f8f442f0b53005707959ba99b4c28be) (2026-04-01) | [Apache-2.0](corpus/agent-inject/LICENSE) | 37 | – | 88 |

## Normal code

| Folder | Upstream | Commit | License | Terraform files | CloudFormation files | Files left out |
|---|---|---|---|---:|---:|---:|
| `aws-cloudformation-templates` | [aws-cloudformation/aws-cloudformation-templates](https://github.com/aws-cloudformation/aws-cloudformation-templates) | [`a0f43bc6d2`](https://github.com/aws-cloudformation/aws-cloudformation-templates/tree/a0f43bc6d20813052892546f445037cf84c75b54) (2025-10-13) | [Apache-2.0](corpus/aws-cloudformation-templates/LICENSE.txt) | – | 300 | 153 |
| `terraform-aws-secure-baseline` | [nozaq/terraform-aws-secure-baseline](https://github.com/nozaq/terraform-aws-secure-baseline) | [`8e41fb01fd`](https://github.com/nozaq/terraform-aws-secure-baseline/tree/8e41fb01fd50bdb041f61c438223cde0f1453e54) (2026-09-13) | [MIT](corpus/terraform-aws-secure-baseline/LICENSE) | 85 | – | 28 |
| `insecurity-inc` | [smartao/insecurity-inc](https://github.com/smartao/insecurity-inc) | [`316a1a89fb`](https://github.com/smartao/insecurity-inc/tree/316a1a89fbddcd03f3597d3175c640a54692afe4) (2026-10-10) | [Apache-2.0](corpus/insecurity-inc/LICENSE) | 80 | – | 43 |
| `widdix-cf-templates` | [widdix/aws-cf-templates](https://github.com/widdix/aws-cf-templates) | [`ff835c920e`](https://github.com/widdix/aws-cf-templates/tree/ff835c920eb32d0d2026eb2abbd6be3986f17f15) (2026-12-10) | [Apache-2.0](corpus/widdix-cf-templates/LICENSE) | – | 67 | 128 |
| `terraform-aws-vpc` | [terraform-aws-modules/terraform-aws-vpc](https://github.com/terraform-aws-modules/terraform-aws-vpc) | [`de96717ffa`](https://github.com/terraform-aws-modules/terraform-aws-vpc/tree/de96717ffa9ef9315ea14687055c0d53f85db5c6) (2026-11-25) | [Apache-2.0](corpus/terraform-aws-vpc/LICENSE) | 77 | – | 33 |
| `ecs-fullstack-app` | [aws-samples/amazon-ecs-fullstack-app-terraform](https://github.com/aws-samples/amazon-ecs-fullstack-app-terraform) | [`98ee8e693a`](https://github.com/aws-samples/amazon-ecs-fullstack-app-terraform/tree/98ee8e693a5ebc4b14f3dfe731bdc786637c1eb4) (2023-04-25) | [MIT-0](corpus/ecs-fullstack-app/LICENSE) | 49 | 1 | 34 |
