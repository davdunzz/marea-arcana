"""Scrive i file .import con le impostazioni giuste per ogni texture, modello e suono."""
import glob,os,re,sys
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/'
def w(f,imp,typ,par,extra=''):
    p=f+'.import'
    if os.path.exists(p) and '--tutto' not in sys.argv:return
    open(p,'w').write(f'[remap]\n\nimporter="{imp}"\ntype="{typ}"\n\n[deps]\n\nsource_file="res://{f[len(R):]}"\n\n[params]\n\n'+'\n'.join(f'{k}={v}' for k,v in par.items())+'\n')
for f in glob.glob(R+'assets/tex/*')+glob.glob(R+'assets/hd/*'):
    n=os.path.basename(f).split('.')[0]
    if f.endswith('.import') or n in('nuvole3d','pelo3d'):continue
    if n in('terreno_d','terreno_n','strati_d','strati_n','interni_d','interni_n') or n[:7] in('arrediA','arrediB'):      # li prepara tools/arr.gd
        open(f+'.import','w').write('[remap]\n\nimporter="skip"\n');continue
    lossless=n in('rumore','cumuli');piena=n in('chioma','occhio','pieghe_n') or n[:4]=='tap_' and n[-2:]=='_n'      # piena: usano tutti e quattro i canali
    w(f,'texture','CompressedTexture2D',{'compress/mode':0 if lossless else 2,'compress/high_quality':'true' if piena else 'false','compress/normal_map':1 if (n.endswith('_n') or n=='increspa') and not piena else 2,'mipmaps/generate':'true','process/fix_alpha_border':'false' if n.startswith(('f_','fr_','sagome','piantine')) else 'true','detect_3d/compress_to':0})
for f in glob.glob(R+'assets/world/*/*.png'):
    w(f,'texture','CompressedTexture2D',{'compress/mode':0,'compress/normal_map':2,'mipmaps/generate':'true','process/fix_alpha_border':'false','detect_3d/compress_to':0})
for f in glob.glob(R+'assets/models/**/*.glb',recursive=True):
    lod='alberi/' in f or ('natura/' in f and 'scoglia' not in f) or 'scuola/' in f      # gli scogli grandi si semplificano da lontano
    t='models/teste/' in f                     # le teste non hanno rilievi: niente tangenti ne' maglie doppie per le ombre
    w(f,'scene','PackedScene',{'nodes/root_type':'""','nodes/apply_root_scale':'true','nodes/root_scale':1.0,'meshes/ensure_tangents':'false' if t else 'true','meshes/generate_lods':'false' if lod else 'true','meshes/create_shadow_meshes':'false' if t else 'true','meshes/light_baking':0,'meshes/force_disable_compression':'false','animation/import':'true','gltf/naming_version':2,'gltf/embedded_image_handling':1})
