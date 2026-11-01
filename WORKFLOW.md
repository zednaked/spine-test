# Workflow: Spine Animations no Godot 4

Guia completo para integrar animações Spine em projetos Godot 4 — desde o recebimento dos assets até a cena rodando em produção.

---

## 0. Setup Inicial (uma vez por projeto)

### 0.1 Copiar os binários da extensão

Copie a pasta `bin/` do spine-test para dentro do projeto Godot:

```bash
cp -r /home/zed/dev/spine-test/bin/ /seu/projeto/Godot/bin/
```

Estrutura que deve ficar no projeto:

```
bin/
├── spine_godot_extension.gdextension
├── spine_godot_extension.gdextension.uid
├── linux/
├── windows/
├── macos/
├── android/
├── ios/
└── web/
```

### 0.2 Verificar o .gdextension

`bin/spine_godot_extension.gdextension` deve ter os caminhos relativos a `res://bin/`:

```ini
[configuration]
entry_symbol = "spine_godot_library_init"
compatibility_minimum = "4.1"

[libraries]
linux.editor.x86_64   = "linux/libspine_godot.linux.editor.x86_64.so"
windows.editor.x86_64 = "windows/libspine_godot.windows.editor.x86_64.dll"
web.debug.wasm32      = "web/libspine_godot.web.template_debug.wasm32.nothreads.wasm"
; ... demais plataformas já estão no arquivo
```

### 0.3 Reiniciar o editor

Feche e reabra o Godot. A extensão carrega na inicialização. Funcionou quando `SpineSprite`, `SpineBoneNode` e `SpineSkeletonDataResource` aparecerem disponíveis como tipos de nó.

### 0.4 Export Web

Se o projeto exporta para Web, no `export_presets.cfg` o preset Web precisa de:

```ini
variant/extensions_support=true   # obrigatório para GDExtensions no browser
variant/thread_support=false      # nothreads — compatibilidade máxima
```

### 0.5 Renderers suportados

Testado e funcionando com **Forward+** e **GL Compatibility** (WebGL 2.0). Nenhuma configuração extra é necessária para trocar entre os dois.

---

## 1. Recebendo os Assets do Animador

O animador exporta 3 arquivos do Spine Editor:

| Arquivo | Descrição |
|---|---|
| `nome.json` | Skeleton data — bones, animations, skins |
| `nome.atlas` | Mapa de regiões das texturas |
| `nome.png` | Spritesheet |

### 1.1 Verificar versão

Abra o `.json` e confira o campo `skeleton.spine`:

```json
{ "skeleton": { "spine": "4.2.43", ... } }
```

A extensão incluída suporta **Spine 4.3.x**.

| Versão recebida | Ação |
|---|---|
| `4.3.x` | OK — importa direto |
| `4.2.x` | Patch necessário (seção 1.2) |
| `4.1.x` ou menor | Pedir re-export ao animador |

### 1.2 Patch de versão (se vier 4.2.x)

O formato JSON entre 4.2 e 4.3 é compatível — só o check de versão falha. Edite a linha do skeleton no `.json`:

```json
"spine": "4.2.43"  →  "spine": "4.3.43"
```

### 1.3 Renomear o arquivo

O importer do Spine reconhece apenas a extensão `.spine-json`:

```bash
mv nome.json nome.spine-json
```

---

## 2. Importando no Projeto

### 2.1 Organizar os arquivos

```
assets/
└── nome_animacao/
    ├── nome.spine-json
    ├── nome.atlas
    └── nome.png
```

### 2.2 Acionar o importer

```bash
godot --headless --editor --path . --quit
```

Verifique se o `.import` foi criado corretamente — **não deve ter** `valid=false`:

```bash
cat assets/nome_animacao/nome.spine-json.import
# deve conter: path="res://.godot/imported/..."
```

### 2.3 Fix manual (se `valid=false` aparecer)

O importer do Spine simplesmente copia o arquivo. Se falhar, crie manualmente:

```bash
# Descobrir o hash do arquivo gerado
HASH=$(ls .godot/imported/ | grep nome.spine-json | grep '.md5' | sed 's/.*-\([a-f0-9]*\)\.md5/\1/')

# Criar o .spjson (cópia direta)
cp assets/nome_animacao/nome.spine-json .godot/imported/nome.spine-json-${HASH}.spjson

# Atualizar o .md5
DEST_MD5=$(md5sum .godot/imported/nome.spine-json-${HASH}.spjson | cut -d' ' -f1)
echo "dest_md5=\"${DEST_MD5}\"" >> .godot/imported/nome.spine-json-${HASH}.md5
```

Editar `assets/nome_animacao/nome.spine-json.import` — remover `valid=false` e adicionar o path:

```ini
[remap]
importer="spine.json"
type="SpineSkeletonFileResource"
uid="uid://..."
path="res://.godot/imported/nome.spine-json-HASH.spjson"

[deps]
source_file="res://assets/nome_animacao/nome.spine-json"
dest_files=["res://.godot/imported/nome.spine-json-HASH.spjson"]

[params]
```

### 2.4 Criar o SpineSkeletonDataResource

Crie `assets/nome_animacao/nome-data.tres` (os UIDs estão nos arquivos `.import`):

```gdresource
[gd_resource type="SpineSkeletonDataResource" format=3 uid="uid://NOVO_UID"]

[ext_resource type="SpineAtlasResource"       uid="uid://UID_DO_ATLAS" path="res://assets/nome_animacao/nome.atlas"       id="1"]
[ext_resource type="SpineSkeletonFileResource" uid="uid://UID_DO_JSON"  path="res://assets/nome_animacao/nome.spine-json" id="2"]

[resource]
atlas_res          = ExtResource("1")
skeleton_file_res  = ExtResource("2")
default_mix        = 0.1
```

---

## 3. Estrutura da Cena

### 3.1 Centralizado em Control (padrão)

```
MinhaAnimacao (Control)        ← full rect, anchors 0→1
└── Center (Control)           ← anchor preset CENTER (8), tamanho fixo
    └── MeuSprite (SpineSprite)← script aqui, scale ajustado
```

**SpineSprite no editor:**
- `skeleton_data_res` → o `.tres` criado
- `preview_skin` → "default" (ou o nome da skin)
- `scale` → ajustar para caber na tela (ex: `0.5, 0.5`)
- `position.y` → ajustar para compensar a origem do skeleton

> A origem do skeleton Spine normalmente não é o centro visual do personagem.
> Ajuste `position.y` até o personagem aparecer centrado na área desejada.

### 3.2 Centralizar dinamicamente

Para o sprite se reposicionar quando o Control pai redimensiona:

```gdscript
func _ready() -> void:
    get_parent().resized.connect(_center)
    _center()

func _center() -> void:
    position = get_parent().size / 2.0
```

### 3.3 Listar bones e animações disponíveis

```gdscript
# Bones
for b in get_skeleton().get_bones():
    print(b.get_data().get_bone_name())

# Animações
for a in get_skeleton_data_res().get_animations():
    print(a.get_name())
```

---

## 4. Controle de Animações

### 4.1 Referência rápida

```gdscript
var state = get_animation_state()

# Toca imediatamente — interrompe qualquer coisa no track
state.set_animation("nome", loop, track)

# Enfileira após a animação atual terminar
state.add_animation("nome", loop, track, delay)

# Velocidade de playback
entry.set_time_scale(0.5)

# Duração em segundos
entry.get_animation().get_duration()
```

### 4.2 Sequência start → idle → end

Padrão mais comum para animações de celebração/feedback:

```gdscript
func play_animation() -> void:
    var state = get_animation_state()
    var start_entry = state.set_animation("1.start", false, 0)
    var idle = state.add_animation("2.idle", false, 0, 0.0)
    idle.set_time_scale(0.5)
    state.add_animation("3.end", false, 0, 0.0)

    # Detectar quando o end terminar
    animation_complete.connect(_on_complete, CONNECT_ONE_SHOT)

func _on_complete(entry: SpineTrackEntry) -> void:
    if entry.get_animation().get_name() == "3.end":
        emit_signal("animation_finished")
```

### 4.3 Interromper imediatamente

```gdscript
state.set_animation("3.end", false, 0)  # corta o que estiver tocando
```

O `default_mix = 0.1` no `.tres` aplica crossfade de 100ms automaticamente nas transições.

---

## 5. Bone Attachment

Para sincronizar um nó Godot com um bone da animação.

### 5.1 Adicionar na cena (.tscn)

```gdresource
[node name="Attach" type="SpineBoneNode" parent="MeuSprite"]
bone_name = "nome_do_bone"
bone_mode = 0
```

Ou via código:

```gdscript
var bone_node = SpineBoneNode.new()
bone_node.bone_name = "nome_do_bone"      # propriedade — não existe set_bone_name()
bone_node.set_bone_mode(SpineConstant.BoneMode_Follow)
add_child(bone_node)
```

### 5.2 Modos disponíveis

| Modo | Uso |
|---|---|
| `BoneMode_Follow` | O nó Godot segue o bone — para exibir elementos junto à animação |
| `BoneMode_Drive` | O bone segue o nó Godot — para controlar a animação via física/código |

### 5.3 O transform do SpineBoneNode é somente leitura

O Follow mode sobrescreve o transform do SpineBoneNode a cada frame com o transform real do bone. **Não adianta alterar position, rotation ou scale do SpineBoneNode** — tudo será resetado.

Para corrigir posição ou flip: faça no **nó filho**, não no SpineBoneNode.

### 5.4 Compensação de scale

O nó filho herda o scale do SpineSprite pai. Se o sprite tem `scale = 0.5`:

```gdresource
[node name="ValueLabel" type="Label" parent="MeuSprite/Attach"]
scale = Vector2(2, 2)   # 0.5 × 2 = 1.0 — tamanho real em jogo
```

O que você vê no editor já é o tamanho real durante o jogo.

### 5.5 Texto ou label invertido

Spine usa Y-up, Godot usa Y-down. O bone pode ter scale negativo após a conversão de coordenadas, causando flip no filho. Descubra qual eixo está invertido e corrija no Label:

```gdresource
scale = Vector2(-2, 2)    # texto espelhado horizontalmente → negar X
scale = Vector2(2, -2)    # texto de cabeça para baixo → negar Y
scale = Vector2(-2, -2)   # ambos
```

---

## 6. Elemento UI Flutuante no Bone

Quando o elemento attachado precisa de anchors, tamanho fixo, ou não deve herdar o scale do skeleton — use CanvasLayer:

```gdscript
var bone_node:      SpineBoneNode
var ui_container:   Control

func _ready() -> void:
    bone_node = SpineBoneNode.new()
    bone_node.bone_name = "attach"
    bone_node.set_bone_mode(SpineConstant.BoneMode_Follow)
    add_child(bone_node)

    var canvas = CanvasLayer.new()
    add_child(canvas)

    ui_container = Panel.new()
    ui_container.custom_minimum_size = Vector2(200, 80)
    canvas.add_child(ui_container)
    # configure filhos com anchors, labels, etc. normalmente

func _process(_delta: float) -> void:
    # Centralizar o container sobre o bone
    var screen_pos = get_viewport().get_canvas_transform() * bone_node.global_position
    ui_container.global_position = screen_pos - ui_container.size / 2.0
```

**Quando usar cada abordagem:**

| Situação | Abordagem |
|---|---|
| Label simples seguindo o bone | Filho direto do SpineBoneNode |
| Elemento com anchors / full rect | CanvasLayer + `_process` |
| Não pode herdar scale do sprite | CanvasLayer + `_process` |

---

## 7. Fade In/Out com a Animação

```gdscript
@onready var value_label: Label = $Attach/ValueLabel

func _ready() -> void:
    value_label.modulate.a = 0.0   # invisível no início

func play_animation() -> void:
    var state       = get_animation_state()
    var start_entry = state.set_animation("1.start", false, 0)

    # Fade in dura exatamente o tempo do start
    var tween = create_tween()
    tween.tween_property(value_label, "modulate:a", 1.0,
        start_entry.get_animation().get_duration())

    state.add_animation("2.idle", false, 0, 0.0).set_time_scale(0.5)
    state.add_animation("3.end", false, 0, 0.0)
```

---

## 8. Tabela de Problemas Comuns

| Sintoma | Causa | Solução |
|---|---|---|
| `set_bone_name` not found | Não existe como método | `bone_node.bone_name = "nome"` (property) |
| `.spine-json.import` com `valid=false` | Importer falhou | Seção 2.3 — fix manual |
| Texto invertido / espelhado | Flip de coordenadas do bone | Negar X ou Y no scale do Label filho |
| Scale do SpineBoneNode resetado | Follow mode sobrescreve todo frame | Corrigir no filho, não no SpineBoneNode |
| Animação não importa — erro de versão | `"spine": "4.2.x"` no JSON | Patch para `"4.3.x"` na linha do skeleton |
| Label minúsculo em jogo | Herda scale 0.5 do SpineSprite | `scale = Vector2(2, 2)` no Label |
| Extensão não funciona no web | extensions_support desativado | `variant/extensions_support=true` no export preset |
| `add_child` falha no `_ready` | Root ainda inicializando | Usar `add_child.call_deferred()` ou adicionar ao próprio nó |
| Idle não transiciona para end | `add_animation` espera loop terminar | Usar `set_animation` para interrupção imediata |
