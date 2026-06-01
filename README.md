# spine-test

Projeto Godot 4 de teste com a extensão [spine-godot](https://github.com/EsotericSoftware/spine-runtimes), explorando animações Spine e attachment de nós a bones específicos.

Testado com export para **Web (HTML5)** — sem suporte a threads (`nothreads`), compatível com a maioria dos browsers modernos.

## Versões

| Componente | Versão |
|---|---|
| Godot | 4.6.3 stable |
| spine-godot GDExtension | compatibilidade mínima 4.1 |
| Export Web | nothreads (sem SharedArrayBuffer) |

## Requisitos

- Godot 4.6+
- [spine-godot GDExtension](https://github.com/EsotericSoftware/spine-runtimes/tree/4.2/spine-godot) (binários já incluídos em `bin/`)

## Como rodar

Abra o projeto no Godot 4 ou rode via terminal:

```bash
godot --path .
```

## Web Export

O projeto está configurado para export Web em `export_presets.cfg` com:

- **Thread support:** desativado (`nothreads`) — sem necessidade de `SharedArrayBuffer` / COOP headers
- **Extensions support:** ativado — necessário para a GDExtension do Spine funcionar no browser
- Output: `spine-test.html` + `.wasm` + `.pck`

Para exportar:

```bash
godot --headless --export-debug "Web" spine-test.html
```

## Controles

| Tecla | Ação |
|-------|------|
| `1` | Velocidade normal |
| `2` | Velocidade lenta |
| `3` | Pausar animação |
| `4` | Velocidade rápida |
| `5` | Animação: run |
| `6` | Animação: walk |
| `7` | Animação: jump |

## Bone Attachment

Demonstra como anexar nós Godot a bones específicos do skeleton Spine usando `SpineBoneNode`:

```gdscript
var bone_node = SpineBoneNode.new()
bone_node.bone_name = "head"                           # propriedade bone_name (String)
bone_node.set_bone_mode(SpineConstant.BoneMode_Follow) # segue o bone
add_child(bone_node)

var label = Label.new()
label.text = "HEAD"
label.scale = Vector2(1.0 / 0.35, 1.0 / 0.35) # compensar escala do SpineSprite
bone_node.add_child(label)
```

### Modos do SpineBoneNode

| Modo | Descrição |
|------|-----------|
| `BoneMode_Follow` | O nó Godot segue o bone (posição/rotação) |
| `BoneMode_Drive` | O bone segue o nó Godot |

### Bones disponíveis no spineboy

`root`, `hip`, `torso`, `head`, `gun`, `gun-tip`, `front-fist`, `rear-fist`, `neck`, e muitos outros — lista completa em `assets/spineboy-pro.spine-json`.

## Assets

Personagem [Spineboy](https://github.com/EsotericSoftware/spine-runtimes/tree/4.2/examples/spineboy) incluído como exemplo oficial do Spine.
