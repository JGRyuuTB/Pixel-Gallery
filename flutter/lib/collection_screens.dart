import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'player/local_video_player.dart';
import 'core/rust_media_bridge.dart';
import 'settings/player_engine_settings.dart';

class AlbumsScreen extends StatefulWidget {
  const AlbumsScreen({super.key});
  @override State<AlbumsScreen> createState() => _AlbumsScreenState();
}
class _AlbumsScreenState extends State<AlbumsScreen> {
  List<AssetPathEntity> albums = [];
  bool loading = true;
  String query = '';
  int columns = 2;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async {
    setState(() => loading = true);
    final preferences = await SharedPreferences.getInstance();
    if (mounted) setState(() => columns = (preferences.getInt('gallery_album_columns') ?? 2).clamp(2, 5).toInt());
    PermissionState permission;
    try {
      permission = await PhotoManager.requestPermissionExtend();
    } catch (_) {
      if (mounted) setState(() => loading = false);
      return;
    }
    if (!permission.isAuth) { if (mounted) setState(() => loading = false); return; }
    try {
      final result = await PhotoManager.getAssetPathList(type: RequestType.common, hasAll: false);
      if (mounted) setState(() { albums = result; loading = false; });
    } catch (_) { if (mounted) setState(() => loading = false); }
  }
  @override Widget build(BuildContext context) {
    final shown = albums.where((a) => a.name.toLowerCase().contains(query.toLowerCase())).toList();
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16,8,16,12),
        child: SearchBar(hintText: 'Buscar álbumes', leading: const Icon(Icons.search), onChanged: (v) => setState(() => query = v))),
      Expanded(child: loading ? const Center(child: CircularProgressIndicator()) :
        shown.isEmpty ? const Center(child: Text('No hay álbumes para mostrar')) :
        RefreshIndicator(onRefresh: load, child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(12,0,12,110),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns,crossAxisSpacing: 12,mainAxisSpacing: 12,childAspectRatio: .94),
          itemCount: shown.length,
          itemBuilder: (context,i) => _AlbumCard(album: shown[i]),
        ))),
    ]);
  }
}
class _AlbumCard extends StatelessWidget {
  const _AlbumCard({required this.album});
  final AssetPathEntity album;
  @override Widget build(BuildContext context) => FutureBuilder<int>(
    future: album.assetCountAsync,
    builder: (context,count) => Card(clipBehavior: Clip.antiAlias, child: InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AlbumDetailScreen(album: album))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: FutureBuilder<List<AssetEntity>>(
          future: album.getAssetListRange(start: 0,end: 1),
          builder: (context,snapshot) {
            final cover = snapshot.data?.isNotEmpty == true ? snapshot.data!.first : null;
            if (cover == null) return const Center(child: Icon(Icons.photo_album_outlined,size:48));
            return FutureBuilder<Uint8List?>(
              future: cover.thumbnailDataWithSize(const ThumbnailSize(480,360)),
              builder: (context,image) => image.data == null ? const Center(child: CircularProgressIndicator()) : Image.memory(image.data!,fit: BoxFit.cover,width: double.infinity));
          })),
        Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
          Text(album.name,maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.titleSmall),
          Text('${count.data ?? 0} elementos',style:Theme.of(context).textTheme.bodySmall),
        ])),
      ]),
    )),
  );
}
class AlbumDetailScreen extends StatefulWidget {
  const AlbumDetailScreen({super.key,required this.album});
  final AssetPathEntity album;
  @override State<AlbumDetailScreen> createState()=>_AlbumDetailScreenState();
}
class _AlbumDetailScreenState extends State<AlbumDetailScreen> {
  List<AssetEntity> assets=[];
  bool loading=true;
  @override void initState(){super.initState();load();}
  Future<void> load() async {
    final count=await widget.album.assetCountAsync;
    final result=await widget.album.getAssetListRange(start:0,end:count);
    if(mounted)setState(() { assets = result; loading = false; });
  }
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(widget.album.name)),
    body:loading?const Center(child:CircularProgressIndicator()):GridView.builder(
      padding:const EdgeInsets.all(2),
      gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:3,crossAxisSpacing:2,mainAxisSpacing:2),
      itemCount:assets.length,
      itemBuilder:(context,i){
        final asset=assets[i];
        return FutureBuilder<Uint8List?>(
          future:asset.thumbnailDataWithSize(const ThumbnailSize(360,360)),
          builder:(context,snapshot)=>InkWell(
            onTap:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>asset.type==AssetType.video?LocalVideoPlayer(asset:asset):_PhotoPreview(asset:asset))),
            child:snapshot.data==null?const ColoredBox(color:Colors.black12):Image.memory(snapshot.data!,fit:BoxFit.cover)));
      }));
}
class _PhotoPreview extends StatelessWidget {
  const _PhotoPreview({required this.asset});
  final AssetEntity asset;
  @override Widget build(BuildContext context)=>Scaffold(backgroundColor:Colors.black,appBar:AppBar(backgroundColor:Colors.black,foregroundColor:Colors.white),body:FutureBuilder<Uint8List?>(
    future:asset.originBytes,builder:(context,s)=>s.data==null?const Center(child:CircularProgressIndicator()):Center(child:InteractiveViewer(child:Image.memory(s.data!,fit:BoxFit.contain)))));
}

class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key});
  @override State<TrashScreen> createState()=>_TrashScreenState();
}
class _TrashScreenState extends State<TrashScreen> {
  static const channel=MethodChannel('com.galleryyou.pixel_gallery/media_trash');
  List<Map<Object?,Object?>> items=[];
  bool loading=true;
  String? error;
  @override void initState(){super.initState();load();}
  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final result=await channel.invokeListMethod<Object?>('listTrash')??[];
      if(mounted)setState(() { items = result.cast<Map<Object?,Object?>>(); loading = false; });
    } on PlatformException catch(e){if(mounted)setState(() { error = e.message ?? 'Papelera no disponible'; loading = false; });}
    catch(e){if(mounted)setState(() { error = e.toString(); loading = false; });}
  }
  Future<void> operation(String method,Map<Object?,Object?> item) async {
    try { await channel.invokeMethod<void>(method,{'uri':item['uri']}); await load(); }
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('No se pudo completar: $e')));}
  }
  Future<void> empty() async {
    final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
      title:const Text('Vaciar papelera'),content:const Text('Los elementos se eliminarán permanentemente.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Vaciar'))]));
    if(yes==true){try{await channel.invokeMethod<void>('emptyTrash');await load();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}
  }
  String _dateLabel(int millis) {
    final date = DateTime.fromMillisecondsSinceEpoch(millis);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    if (day == today) return 'Hoy';
    if (day == today.subtract(const Duration(days: 1))) return 'Ayer';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Widget _trashTile(Map<Object?, Object?> item) {
    final expires = item['expiresMillis'] as int? ?? 0;
    final days = ((expires - DateTime.now().millisecondsSinceEpoch) / 86400000).ceil().clamp(0, 30);
    return ListTile(
      leading: CircleAvatar(child: Icon(item['isVideo'] == true ? Icons.videocam_outlined : Icons.image_outlined)),
      title: Text(item['name'] as String? ?? 'Archivo', maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(days == 0 ? 'Se eliminará pronto' : '$days días restantes'),
      trailing: PopupMenuButton<String>(
        onSelected: (value) => operation(value == 'restore' ? 'restore' : 'deleteForever', item),
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'restore', child: Text('Restaurar')),
          PopupMenuItem(value: 'delete', child: Text('Eliminar definitivamente')),
        ],
      ),
    );
  }

  @override Widget build(BuildContext context){
    if(loading)return const Center(child:CircularProgressIndicator());
    if(error!=null)return Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.info_outline,size:48),Text(error!,textAlign:TextAlign.center),FilledButton(onPressed:load,child:const Text('Reintentar'))])));
    if(items.isEmpty)return const Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.delete_outline,size:56),SizedBox(height:12),Text('La papelera está vacía'),Text('Los archivos eliminados aparecerán aquí.')]));
    final groups = <String, List<Map<Object?, Object?>>>{};
    for (final item in items) {
      final millis = item['dateMillis'] as int? ?? 0;
      groups.putIfAbsent(_dateLabel(millis), () => <Map<Object?, Object?>>[]).add(item);
    }
    return Column(children:[
      Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:8),child:Row(children:[Expanded(child:Text('${items.length} elementos · se eliminan a los 30 días',style:Theme.of(context).textTheme.bodySmall)),TextButton.icon(onPressed:empty,icon:const Icon(Icons.delete_sweep),label:const Text('Vaciar'))])),
      Expanded(child:RefreshIndicator(onRefresh:load,child:ListView(
        padding:const EdgeInsets.only(bottom:100),
        children:[
          for (final group in groups.entries) ...[
            Padding(padding:const EdgeInsets.fromLTRB(16,16,16,6),child:Text(group.key,style:Theme.of(context).textTheme.titleSmall)),
            for (final item in group.value) _trashTile(item),
          ],
        ],
      ))),
    ]);
  }
}

class GallerySettingsScreen extends StatefulWidget {
  const GallerySettingsScreen({super.key,required this.onChanged});
  final VoidCallback onChanged;
  @override State<GallerySettingsScreen> createState()=>_GallerySettingsScreenState();
}
class _GallerySettingsScreenState extends State<GallerySettingsScreen>{
  bool loading=true,pureBlack=false,dynamicColors=true,glass=true,animations=true,floating=true,hideScroll=true;
  int themeMode=0,columns=3,albumColumns=2,labels=0,indicator=0,haptics=2,progress=1,panelBorder=0,panelAlign=1,navAccent=0;
  bool floatingPanel=true;
  double panelWidth=100,panelThickness=100,panelSize=100,panelBottom=0,displayScale=1,navHeight=68;
  double blur=7;
  String query='';
  PlayerEngine engine = PlayerEngine.media3;
  @override void initState(){super.initState();load();}
  Future<void> load() async {
    final p=await SharedPreferences.getInstance();
    final selectedEngine = await PlayerEngineSettings.load();
    if(!mounted)return;
    setState((){
      themeMode=p.getInt('gallery_theme_mode')??0;
      pureBlack=p.getBool('gallery_pure_black')??false;
      dynamicColors=p.getBool('gallery_dynamic_colors')??true;
      blur=p.getDouble('gallery_blur')??7;
      glass=p.getBool('gallery_liquid_glass')??true;
      animations=p.getBool('gallery_animations')??true;
      haptics=p.getInt('gallery_haptics')??2;
      columns=p.getInt('gallery_columns')??3;
      albumColumns=p.getInt('gallery_album_columns')??2;
      labels=p.getInt('gallery_nav_labels')??0;
      indicator=p.getInt('gallery_nav_indicator')??0;
      navAccent=p.getInt('gallery_nav_accent')??0;
      displayScale=p.getDouble('gallery_display_scale')??1;
      navHeight=p.getDouble('gallery_nav_height')??68;
      floating=p.getBool('gallery_nav_floating')??true;
      hideScroll=p.getBool('gallery_nav_hide_scroll')??true;
      progress=p.getInt('gallery_progress_style')??1;
      floatingPanel=p.getBool('gallery_player_floating')??false;
      panelBorder=p.getInt('gallery_player_border')??0;
      panelWidth=p.getDouble('gallery_player_width')??100;
      panelThickness=p.getDouble('gallery_player_thickness')??100;
      panelSize=p.getDouble('gallery_player_size')??100;
      panelBottom=p.getDouble('gallery_player_bottom')??10;
      panelAlign=p.getInt('gallery_player_align')??1;
      engine=selectedEngine;
      loading=false;
    });
  }
  Future<void> save(String key,Object value) async {
    final p=await SharedPreferences.getInstance();
    if(value is bool)await p.setBool(key,value);
    if(value is int)await p.setInt(key,value);
    if(value is double)await p.setDouble(key,value);
    widget.onChanged();
  }
  Widget section(String title,List<Widget> children)=>Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:Theme.of(context).textTheme.titleMedium),const SizedBox(height:8),...children])));
  bool match(String text)=>query.isEmpty||text.toLowerCase().contains(query.toLowerCase());
  @override Widget build(BuildContext context){
    if(loading)return const Center(child:CircularProgressIndicator());
    final sections=<Widget>[];
    if (match('tema apariencia claro oscuro amoled colores escala tamaño')) { sections.add(section('Apariencia',[
      SegmentedButton<int>(segments:const[ButtonSegment(value:0,label:Text('Sistema')),ButtonSegment(value:1,label:Text('Claro')),ButtonSegment(value:2,label:Text('Oscuro'))],selected:{themeMode},onSelectionChanged:(v){setState(()=>themeMode=v.first);save('gallery_theme_mode',themeMode);}),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Negro puro AMOLED'),value:pureBlack,onChanged:(v){setState(()=>pureBlack=v);save('gallery_pure_black',v);}),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Colores dinámicos Material You'),value:dynamicColors,onChanged:(v){setState(()=>dynamicColors=v);save('gallery_dynamic_colors',v);}),
      ListTile(contentPadding:EdgeInsets.zero,title:const Text('Escala de visualización'),trailing:Text('${(displayScale*100).round()}%')),
      Slider(value:displayScale,min:0.85,max:1.2,divisions:7,onChanged:(v){setState(()=>displayScale=v);save('gallery_display_scale',v);}),
    ])); }
    if (match('galería álbumes columnas cuadrícula')) { sections.add(section('Galería y álbumes',[
      ListTile(contentPadding:EdgeInsets.zero,title:const Text('Columnas de la cuadrícula'),trailing:Text(columns.toString())),
      Slider(value:columns.toDouble(),min:2,max:5,divisions:3,onChanged:(v){setState(()=>columns=v.round());save('gallery_columns',columns);}),
      ListTile(contentPadding:EdgeInsets.zero,title:const Text('Columnas de álbumes'),trailing:Text(albumColumns.toString())),
      Slider(value:albumColumns.toDouble(),min:2,max:5,divisions:3,onChanged:(v){setState(()=>albumColumns=v.round());save('gallery_album_columns',albumColumns);}),
    ])); }
    if (match('navegación barra etiquetas indicadores flotante desplazamiento altura acento color')) { sections.add(section('Barra de navegación',[
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Barra flotante'),value:floating,onChanged:(v){setState(()=>floating=v);save('gallery_nav_floating',v);}),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Ocultar al desplazarse'),value:hideScroll,onChanged:(v){setState(()=>hideScroll=v);save('gallery_nav_hide_scroll',v);}),
      ListTile(contentPadding:EdgeInsets.zero,title:const Text('Altura de la barra'),trailing:Text('${navHeight.round()} dp')),
      Slider(value:navHeight,min:60,max:84,divisions:6,onChanged:(v){setState(()=>navHeight=v);save('gallery_nav_height',v);}),
      const Text('Etiquetas'),
      SegmentedButton<int>(segments:const[ButtonSegment(value:0,label:Text('Siempre')),ButtonSegment(value:1,label:Text('Activa')),ButtonSegment(value:2,label:Text('Iconos'))],selected:{labels},onSelectionChanged:(v){setState(()=>labels=v.first);save('gallery_nav_labels',labels);}),
      const SizedBox(height:8),const Text('Indicador'),
      SegmentedButton<int>(segments:const[ButtonSegment(value:0,label:Text('Píldora')),ButtonSegment(value:1,label:Text('Burbuja')),ButtonSegment(value:2,label:Text('Punto'))],selected:{indicator},onSelectionChanged:(v){setState(()=>indicator=v.first);save('gallery_nav_indicator',indicator);}),
      const SizedBox(height:8),const Text('Color de acento'),
      SegmentedButton<int>(segments:const[ButtonSegment(value:0,label:Text('Primario')),ButtonSegment(value:1,label:Text('Secundario')),ButtonSegment(value:2,label:Text('Terciario'))],selected:{navAccent},onSelectionChanged:(v){setState(()=>navAccent=v.first);save('gallery_nav_accent',navAccent);}),
    ])); }
    if (match('reproductor progreso estilo onda hilo píldora puntos ecualizador neón panel flotante ancho grosor tamaño borde alineación')) { sections.add(section('Reproductor',[
      const Text('Estilo de progreso'),
      Wrap(spacing:6,runSpacing:6,children:List.generate(7,(i)=>ChoiceChip(label:Text(['Clásico','Onda','Hilo','Píldora','Puntos','Ecualizador','Neón'][i]),selected:progress==i,onSelected:(_){setState(()=>progress=i);save('gallery_progress_style',i);}))),
      const Divider(height:24),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Panel flotante'),value:floatingPanel,onChanged:(v){setState(()=>floatingPanel=v);save('gallery_player_floating',v);}),
      const Text('Borde del panel'),
      SegmentedButton<int>(segments:const[ButtonSegment(value:0,label:Text('Ninguno')),ButtonSegment(value:1,label:Text('Tema')),ButtonSegment(value:2,label:Text('Animado'))],selected:{panelBorder},onSelectionChanged:(v){setState(()=>panelBorder=v.first);save('gallery_player_border',panelBorder);}),
      ListTile(contentPadding:EdgeInsets.zero,title:const Text('Ancho'),trailing:Text('${panelWidth.round()}%')),
      Slider(value:panelWidth,min:75,max:100,onChanged:(v){setState(()=>panelWidth=v);save('gallery_player_width',v);}),
      ListTile(contentPadding:EdgeInsets.zero,title:const Text('Grosor'),trailing:Text('${panelThickness.round()}%')),
      Slider(value:panelThickness,min:85,max:150,onChanged:(v){setState(()=>panelThickness=v);save('gallery_player_thickness',v);}),
      ListTile(contentPadding:EdgeInsets.zero,title:const Text('Tamaño de controles'),trailing:Text('${panelSize.round()}%')),
      Slider(value:panelSize,min:80,max:130,onChanged:(v){setState(()=>panelSize=v);save('gallery_player_size',v);}),
      ListTile(contentPadding:EdgeInsets.zero,title:const Text('Separación inferior'),trailing:Text('${panelBottom.round()} dp')),
      Slider(value:panelBottom,min:0,max:60,onChanged:(v){setState(()=>panelBottom=v);save('gallery_player_bottom',v);}),
      const Text('Alineación del panel'),
      SegmentedButton<int>(segments:const[ButtonSegment(value:0,label:Text('Izquierda')),ButtonSegment(value:1,label:Text('Centro')),ButtonSegment(value:2,label:Text('Derecha'))],selected:{panelAlign},onSelectionChanged:(v){setState(()=>panelAlign=v.first);save('gallery_player_align',panelAlign);}),
    ])); }
    if (match('efectos desenfoque blur liquid glass animaciones háptica vibración')) { sections.add(section('Efectos y respuesta',[
      ListTile(contentPadding:EdgeInsets.zero,title:const Text('Intensidad del desenfoque'),trailing:Text('${blur.round()}%')),
      Slider(value:blur,min:0,max:100,onChanged:(v){setState(()=>blur=v);save('gallery_blur',v);}),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Liquid Glass'),value:glass,onChanged:(v){setState(()=>glass=v);save('gallery_liquid_glass',v);}),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Animaciones de interfaz'),value:animations,onChanged:(v){setState(()=>animations=v);save('gallery_animations',v);}),
      const Text('Respuesta háptica'),
      SegmentedButton<int>(segments:const[ButtonSegment(value:0,label:Text('Off')),ButtonSegment(value:1,label:Text('Sutil')),ButtonSegment(value:2,label:Text('Equilibrada')),ButtonSegment(value:3,label:Text('Expresiva'))],selected:{haptics},onSelectionChanged:(v){setState(()=>haptics=v.first);save('gallery_haptics',haptics);}),
    ])); }
    if (match('motor reproducción Media3 MPV aplicación')) { sections.add(section('Reproducción',[
      SegmentedButton<PlayerEngine>(
        segments: const [
          ButtonSegment(value: PlayerEngine.media3, label: Text('Media3')),
          ButtonSegment(value: PlayerEngine.mpv, label: Text('MPV')),
        ],
        selected: {engine},
        onSelectionChanged: (v) async {
          final selected = v.first;
          setState(() => engine = selected);
          await PlayerEngineSettings.save(selected);
        },
      ),
      const SizedBox(height: 6),
      Text(engine == PlayerEngine.media3 ? 'Motor predeterminado de Android.' : 'Motor alternativo con amplia compatibilidad multimedia.', style: Theme.of(context).textTheme.bodySmall),
    ])); }
    if (match('idioma actualizaciones acerca versión aplicación')) { sections.add(section('Aplicación',[
      const ListTile(leading:Icon(Icons.language),title:Text('Idioma'),subtitle:Text('Usar el idioma del dispositivo')),
      const ListTile(leading:Icon(Icons.system_update),title:Text('Actualizaciones'),subtitle:Text('La comprobación automática requiere el servicio de actualización nativo')),
      ListTile(leading:const Icon(Icons.info_outline),title:const Text('Acerca de Pixel Gallery'),subtitle:FutureBuilder<String>(future:RustMediaBridge.version(),builder:(context,snapshot)=>Text(snapshot.hasData ? 'Galería local · Rust ${snapshot.data!}' : 'Galería local · Flutter + Rust'))),
    ])); }
    return ListView(padding:const EdgeInsets.fromLTRB(16,8,16,120),children:[
      SearchBar(hintText:'Buscar ajustes',leading:const Icon(Icons.search),onChanged:(v)=>setState(()=>query=v)),
      const SizedBox(height:12),
      if(sections.isEmpty)const Padding(padding:EdgeInsets.all(32),child:Center(child:Text('No se encontraron ajustes'))),
      ...sections,
    ]);
  }
}
