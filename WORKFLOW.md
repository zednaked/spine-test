# Workflow: Spine Animations no Godot 4

Guia completo para integrar animações Spine no Godot 4 — desde o recebimento do arquivo do animador até a implementação em produção no **Cavalinho da Sorte**.

---

## 0. Setup Inicial (apenas uma vez por projeto)

Antes de qualquer coisa, o projeto Godot precisa ter a extensão Spine instalada.

### 0.1 Copiar os binários

Do projeto spine-test (`/home/zed/dev/spine-test/bin/`), copie a pasta `bin/` inteira para dentro do projeto Godot:

```bash
cp -r /home/zed/dev/spine-test/bin/ /caminho/do/projeto/Godot/bin/
```

A pasta `bin/` contém os binários para todas as plataformas:

```
bin/
├── spine_godot_extension.gdextension   ← arquivo de registro da extensão
├── spine_godot_extension.gdextension.uid
├── linux/   ← editor + debug + release
├── windows/
├── macos/
├── android/
├── ios/
└── web/     ← wasm com e sem threads
```

### 0.2 Verificar o .gdextension

O arquivo `bin/spine_godot_extension.gdextension` aponta para os binários. Confirme que os caminhos estão relativos a `res://bin/`:

```ini
[configuration]
entry_symbol = "spine_godot_library_init"
compatibility_minimum = "4.1"

[libraries]
linux.editor.x86_64 = "linux/libspine_godot.linux.editor.x86_64.so"
windows.editor.x86_64 = "windows/libspine_godot.windows.editor.x86_64.dll"
web.debug.wasm32 = "web/libspine_godot.web.template_debug.wasm32.nothreads.wasm"
; ... demais plataformas
```

### 0.3 Reiniciar o editor

Após copiar os binários, feche e reabra o Godot. A extensão carrega na inicialização — você saberá que funcionou quando os tipos `SpineSprite`, `SpineBoneNode`, `SpineSkeletonDataResource` aparecerem disponíveis.

### 0.4 Configurar o export para Web

No `export_presets.cfg`, garanta estas opções no preset Web:

```ini
[preset.0.options]
variant/extensions_support=true   # obrigatório para GDExtensions no browser
variant/thread_support=false      # nothreads — compatibilidade máxima sem COOP headers
```

---

## 1. Recebendo os Assets do Animador

O animador exporta 3 arquivos do Spine Editor:

| Arquivo | Descrição |
|---|---|
| `nome.json` | Skeleton data — bones, animations, skins |
| `nome.atlas` | Mapa de regiões das texturas |
| `nome.png` | Spritesheet / texture atlas |

### 1.1 Verificar versão do Spine

Abra o `.json` e cheque o campo `skeleton.spine`:

```json
{ "skeleton": { "spine": "4.2.43", ... } }
```

A extensão spine-godot incluída no projeto suporta **Spine 4.3.x**.

- Se vier `4.3.x` → OK, importa direto
- Se vier `4.2.x` → patch necessário (ver seção 2.2)
- Se vier `4.1.x` ou anterior → pedir re-export ao animador

### 1.2 Renomear o arquivo

O Godot reconhece o importer do Spine apenas pela extensão `.spine-json`:

```bash
mv nome.json nome.spine-json
```

---

## 2. Adicionando ao Projeto

### 2.1 Copiar os arquivos

```
assets/
└── nome_animacao/
    ├── nome.spine-json
    ├── nome.atlas
    └── nome.png
```

### 2.2 Patch de versão (se necessário)

Se o JSON veio com `"spine": "4.2.x"`, altere para `"4.3.x"` na linha 2:

```json
{ "skeleton": { "spine": "4.3.43", ... } }
```

O formato JSON entre 4.2 e 4.3 é compatível — só o check de versão falha.

### 2.3 Importar no editor

Rode o editor headless para acionar o importer:

```bash
godot --headless --editor --path . --quit
```

Verifique se o `.import` foi criado **sem** `valid=false`:

```bash
cat assets/nome_animacao/nome.spine-json.import
# deve ter: path="res://.godot/imported/..."
```

### 2.4 Fix manual (se `valid=false` aparecer)

Acontece quando o importer falha silenciosamente. Solução:

```bash
HASH=$(ls .godot/imported/ | grep nome.spine-json | grep .md5 | sed 's/.*-\([a-f0-9]*\)\.md5/\1/')

# O importer só copia o arquivo — criar manualmente o destino
cp assets/nome_animacao/nome.spine-json .godot/imported/nome.spine-json-${HASH}.spjson

# Calcular md5
DEST_MD5=$(md5sum .godot/imported/nome.spine-json-${HASH}.spjson | cut -d' ' -f1)
echo "dest_md5=\"${DEST_MD5}\"" >> .godot/imported/nome.spine-json-${HASH}.md5
```

Editar o `.import` para adicionar o `path` e remover `valid=false`:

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

### 2.5 Criar o SpineSkeletonDataResource

Crie `assets/nome_animacao/nome-data.tres`:

```gdresource
[gd_resource type="SpineSkeletonDataResource" format=3 uid="uid://NOVO_UID"]

[ext_resource type="SpineAtlasResource" uid="uid://DO_ATLAS_IMPORT" path="res://assets/nome_animacao/nome.atlas" id="1"]
[ext_resource type="SpineSkeletonFileResource" uid="uid://DO_SPINE_JSON_IMPORT" path="res://assets/nome_animacao/nome.spine-json" id="2"]

[resource]
atlas_res = ExtResource("1")
skeleton_file_res = ExtResource("2")
default_mix = 0.1
```

Os UIDs estão nos respectivos arquivos `.import`.

---

## 3. Estrutura da Cena

### 3.1 Centralizado numa Control (caso padrão)

```
NomeAnimacao (Control)           ← full rect, anchors 0→1
└── Center (Control)             ← anchor preset = CENTER (8)
    └── NomeSprite (SpineSprite) ← script aqui
        └── Attach (SpineBoneNode) ← bone_name = "attach"
            └── ValueLabel (Label)
```

**Configuração do SpineSprite no editor:**
- `skeleton_data_res` → o `.tres` criado
- `preview_skin` → "default"
- `scale` → ajustar para caber no viewport (ex: `0.5, 0.5`)
- `position` → ajustar Y para compensar origem do skeleton

> A origem do skeleton Spine geralmente não é o centro visual do personagem.
> Ajuste `position.y` até o personagem aparecer centralizado na tela.

### 3.2 Renderer GL Compatibility (Cavalinho da Sorte)

O Cavalinho usa **GL Compatibility** (WebGL 2.0), não Forward+.  
A extensão Spine funciona com ambos — **testado e confirmado**, nenhuma configuração extra necessária.

### 3.3 Web Export com Spine

No `export_presets.cfg`, obrigatório:

```ini
variant/extensions_support=true    # habilita GDExtensions no web
variant/thread_support=false       # nothreads — compatibilidade máxima
```

O binário wasm correto é `libspine_godot.web.template_debug.wasm32.nothreads.wasm`.

---

## 4. Controle de Animações

### 4.1 Listar bones e animações disponíveis

```gdscript
# Bones
for b in get_skeleton().get_bones():
    print(b.get_data().get_bone_name())

# Animações
for a in get_skeleton_data_res().get_animations():
    print(a.get_name())
```

### 4.2 Sequência padrão (start → idle → end)

```gdscript
func play_win(prize: float) -> void:
    var state = get_animation_state()
    var start_entry = state.set_animation("1.start", false, 0)
    var idle = state.add_animation("2.idle", false, 0, 0.0)
    idle.set_time_scale(0.5)
    state.add_animation("3.end", false, 0, 0.0)

    # Saber quando o end terminou
    animation_complete.connect(_on_complete, CONNECT_ONE_SHOT)

func _on_complete(entry: SpineTrackEntry) -> void:
    if entry.get_animation().get_name() == "3.end":
        emit_signal("animation_finished")
```

### 4.3 Referência rápida

| Método | Uso |
|---|---|
| `state.set_animation("nome", loop, track)` | Toca imediatamente, interrompe qualquer coisa |
| `state.add_animation("nome", loop, track, delay)` | Enfileira após a atual |
| `entry.set_time_scale(0.5)` | Velocidade do playback |
| `entry.get_animation().get_duration()` | Duração em segundos |
| `animation_complete` | Sinal emitido ao fim de cada animação |

---

## 5. Bone Attachment (Sincronizar elemento com bone)

### 5.1 Setup

```gdscript
# bone_name é propriedade, não método
var bone_node = SpineBoneNode.new()
bone_node.bone_name = "attach"                         # ← property, não set_bone_name()
bone_node.set_bone_mode(SpineConstant.BoneMode_Follow)
add_child(bone_node)
```

Ou direto na cena `.tscn` como filho do SpineSprite:

```gdresource
[node name="Attach" type="SpineBoneNode" parent="NomeSprite"]
bone_name = "attach"
bone_mode = 0
```

### 5.2 Scale compensation

O Label herda o scale do SpineSprite pai. Se o sprite tem `scale = 0.5`:

```gdresource
[node name="ValueLabel" type="Label" parent="NomeSprite/Attach"]
scale = Vector2(2, 2)   # compensa o 0.5 do pai → tamanho real em jogo
```

O que você vê no editor é o tamanho real em jogo.

### 5.3 Flip do sistema de coordenadas

Spine usa Y-up, Godot usa Y-down. O SpineBoneNode aplica o transform do bone em runtime — **o scale do SpineBoneNode é sobrescrito a cada frame** e não pode ser alterado manualmente.

Se o label aparecer invertido, corrija no Label filho:

```gdresource
scale = Vector2(-2, 2)   # inverte X  (texto espelhado horizontalmente)
scale = Vector2(2, -2)   # inverte Y  (texto de cabeça para baixo)
scale = Vector2(-2, -2)  # inverte ambos
```

Descubra qual flip aplicar rodando e observando o resultado.

### 5.4 Label invisível no ready, fade in com animação

```gdscript
@onready var value_label: Label = $Attach/ValueLabel

func _ready() -> void:
    value_label.modulate.a = 0.0  # começa invisível

func play_win(prize: float) -> void:
    value_label.text = Helpers.format_currency(prize)
    var state = get_animation_state()
    var start_entry = state.set_animation("1.start", false, 0)
    # fade in dura exatamente o tempo do start
    var tween = create_tween()
    tween.tween_property(value_label, "modulate:a", 1.0,
        start_entry.get_animation().get_duration())
    state.add_animation("2.idle", false, 0, 0.0).set_time_scale(0.5)
    state.add_animation("3.end", false, 0, 0.0)
```

---

## 6. Ancoragem no Centro via Control

Quando precisar que a animação fique centralizada numa área específica:

```
Container (Control) ← tamanho definido pelo pai (full rect, VBox, etc.)
└── NomeSprite (SpineSprite) ← centralizado dinamicamente
```

```gdscript
# No script do SpineSprite:
func _ready() -> void:
    get_parent().resized.connect(_center)
    _center()

func _center() -> void:
    position = get_parent().size / 2.0
```

---

## 7. UI Flutuante no Bone (CanvasLayer)

Quando o elemento de UI precisa de anchors, tamanho, ou não deve herdar o scale do skeleton:

```gdscript
var bone_node: SpineBoneNode
var ui_container: Control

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
    # configure filhos com anchors normalmente aqui

func _process(_delta: float) -> void:
    var screen_pos = get_viewport().get_canvas_transform() * bone_node.global_position
    ui_container.global_position = screen_pos - ui_container.size / 2.0
```

---

## 8. Integração no Cavalinho da Sorte

### 8.1 Onde fica

A animação de vitória substitui (ou enriquece) o `WinOverlay` existente em:

```
Godot/Scenes/win_overlay/win_overlay.tscn
Godot/Scripts/win_overlay.gd
```

O overlay é chamado em `portrait.gd:681`:

```gdscript
win_overlay.show_win(prize, true)
await win_overlay.animation_finished
```

### 8.2 Como integrar

1. Adicionar a extensão Spine ao projeto (copiar `bin/` do spine-test)
2. Criar `Godot/bin/spine_godot_extension.gdextension` (copiar do spine-test)
3. Copiar os assets em `Godot/assets/animacoes/vitoria/`
4. Criar a cena `Godot/Scenes/win_overlay/spine_win.tscn` (baseada em `pp_win.tscn`)
5. Instanciar dentro de `win_overlay.tscn` ou substituir o conteúdo existente
6. Adaptar `win_overlay.gd` para:
   - Repassar o `prize` para o label da animação Spine
   - Aguardar o sinal `animation_complete` do `3.end` antes de emitir `animation_finished`

### 8.3 Adaptar win_overlay.gd

```gdscript
# Exemplo de integração mínima
@onready var spine_win = $SpineWin  # a cena Spine

func show_win(prize: float, is_big_win: bool) -> void:
    visible = true
    if is_big_win:
        spine_win.play_win(prize)  # chama o método da cena Spine
        await spine_win.animation_finished
        visible = false
        emit_signal("animation_finished")
    else:
        # fluxo original para wins menores
        _play_animation()
```

### 8.4 Checklist de deploy

- [ ] `bin/` com binários Spine copiados para `Godot/bin/`
- [ ] `spine_godot_extension.gdextension` presente em `Godot/bin/`
- [ ] `export_presets.cfg` com `extensions_support=true` e `thread_support=false`
- [ ] Assets em `Godot/assets/animacoes/vitoria/` corretamente importados
- [ ] Viewport 700×1370 — ajustar scale/position do SpineSprite conforme necessário
- [ ] Renderer GL Compatibility — sem configuração extra, mas testar no browser
- [ ] Sinal `animation_finished` emitido após `3.end` (portrait.gd aguarda esse sinal)

---

## 9. Referência Rápida de Problemas

| Sintoma | Causa | Solução |
|---|---|---|
| `set_bone_name` not found | Não existe — é propriedade | `bone_node.bone_name = "nome"` |
| `.spine-json.import` com `valid=false` | Importer falhou | Seção 2.4 — fix manual |
| Texto invertido/espelhado | Flip do bone no Godot | Negar X ou Y no scale do Label |
| Scale do SpineBoneNode resetado | Follow mode sobrescreve transform | Corrigir no filho, não no SpineBoneNode |
| Animação não importa (erro de versão) | `"spine": "4.2.x"` no JSON | Patch para `"4.3.x"` no JSON |
| Label tiny em jogo | Herda scale 0.5 do SpineSprite | `scale = Vector2(2, 2)` no Label |
| Extensão não funciona no web | Extensions support desativado | `variant/extensions_support=true` no export |
| `add_child` falha no `_ready` | Root ocupado | Usar `add_child.call_deferred()` ou adicionar ao próprio nó |
