import SwiftUI
struct Tracks:View {
    @ObservedObject var m:Model
    let album:Record,tint:Color
    var body:some View {
        VStack(alignment:.leading,spacing:9){
            HStack(spacing:12) {
                Cover(song:album.songs[0]).frame(width:54,height:54).clipShape(RoundedRectangle(cornerRadius:6))
                VStack(alignment:.leading,spacing:3){
                    Text(album.songs[0].artist).font(.system(size:12,weight:.medium)).foregroundStyle(tint).lineLimit(1)
                    Text(album.name).font(.system(size:18,weight:.bold)).lineLimit(1).help(album.name)
                    Text([album.year,"\(album.songs.count) Titel","\(Int(album.songs.reduce(0){$0+$1.duration}/60)) Min."].filter{!$0.isEmpty}.joined(separator:"  ·  ")).foregroundStyle(Color.secondaryWhite).font(.system(size:12))
                }
                Spacer()
                Glyph("play.fill","Album abspielen",13){m.tracksOpen=false;m.play(album.songs[0],in:album.songs)}.foregroundStyle(.black).background(tint,in:Circle())
                Glyph("xmark","Titelliste schließen",13){m.tracksOpen=false}.background(.white.opacity(0.09),in:Circle())
            }.padding(.horizontal,8)
            Divider()
            ScrollViewReader {proxy in
                ScrollView {
                    LazyVStack(spacing:2){
                        ForEach(album.songs){s in
                            let active=m.current?.id==s.id
                            HStack(spacing:5){
                                Button {
                                    m.tracksOpen=false
                                    if active && m.queue==album.songs {m.toggle()} else {m.play(s,in:album.songs)}
                                } label:{
                                    HStack(spacing:10){
                                        Group {if active {Image(systemName:m.playing ? "waveform":"play.fill")}else{Text(String(format:"%02d",(album.songs.firstIndex(of:s) ?? 0)+1))}}.font(.system(size:11,weight:.medium)).frame(width:22).foregroundStyle(active ? tint:.secondaryWhite)
                                        Text(s.title).font(.system(size:13,weight:.medium)).foregroundStyle(active ? tint:.white).lineLimit(1)
                                        Spacer()
                                        Text(s.duration>0 ? clock(s.duration):"–:––").font(.system(size:11,design:.monospaced)).foregroundStyle(Color.secondaryWhite)
                                    }.contentShape(Rectangle())
                                }.buttonStyle(.plain).help(s.title)
                                Glyph(m.favorites.contains(s.id) ? "heart.fill":"heart","Favorit umschalten",12){m.star(s)}.foregroundStyle(m.favorites.contains(s.id) ? tint:.secondaryWhite)
                            }.padding(.horizontal,5).frame(height:33).background(active ? tint.opacity(0.12):.clear,in:RoundedRectangle(cornerRadius:7)).id(s.id)
                        }
                    }
                }.onChange(of:m.current?.id,initial:true){_,id in if let id {proxy.scrollTo(id,anchor:.center)}}
            }
        }.padding(14).background(.white.opacity(0.036),in:RoundedRectangle(cornerRadius:17)).overlay(RoundedRectangle(cornerRadius:17).stroke(.white.opacity(0.075)))
    }
}
struct Browse:View {
    @ObservedObject var m:Model
    let tint:Color
    func arrows(_ value:Int,_ count:Int,_ change:@escaping(Int)->Void)->some View {
        HStack(spacing:10){
            Text(String(format:"%02d / %02d",value+1,count)).font(.system(size:12,weight:.medium,design:.monospaced)).foregroundStyle(Color.secondaryWhite)
            Glyph("chevron.left","Zurück",14){change((value+count-1)%count)}.background(.white.opacity(0.08),in:Circle())
            Glyph("chevron.right","Weiter",14){change((value+1)%count)}.background(.white.opacity(0.08),in:Circle())
        }.disabled(count<2)
    }
    func selectArtist(_ i:Int){
        let artist=m.library[i]
        if artist.name != m.selected {m.selected=artist.name;m.albumID=artist.albums[0].id;m.tracksOpen=false}
    }
    func selectAlbum(_ i:Int){if let a=m.artist{m.albumID=a.albums[i].id}}
    var body:some View {
        if let artist=m.artist,let album=m.album {
            let ai=m.library.firstIndex{$0.name==m.selected} ?? 0
            let ri=artist.albums.firstIndex{$0.id==m.albumID} ?? 0
            VStack(spacing:8) {
                HStack{
                    Text("Interpreten").font(.system(size:23,weight:.bold)).tracking(-0.7)
                    Spacer()
                    arrows(ai,m.library.count,selectArtist)
                }.padding(.horizontal,24)
                Flow(items:m.library.map{Sleeve(name:$0.name,song:$0.cover)},portrait:true,selected:ai,tint:tint,choose:selectArtist,activate:{}).id(m.library.count)
                Divider().padding(.horizontal,24)
                HStack(spacing:9){
                    Text("Alben").font(.system(size:23,weight:.bold)).tracking(-0.7)
                    Text(" /  "+artist.name).font(.system(size:16,weight:.medium)).foregroundStyle(tint).lineLimit(1)
                    Spacer()
                    arrows(ri,artist.albums.count,selectAlbum)
                }.padding(.horizontal,24)
                Flow(items:artist.albums.map{Sleeve(name:$0.name,song:$0.songs[0])},portrait:false,selected:ri,tint:tint,choose:selectAlbum,activate:{m.tracksOpen=true}).id(artist.name)
                HStack(spacing:14){
                    VStack(alignment:.leading,spacing:4){
                        Text(album.name).font(.system(size:16,weight:.semibold)).lineLimit(1).help(album.name)
                        Text([album.year,"\(album.songs.count) Titel"].filter{!$0.isEmpty}.joined(separator:"   ·   ")).font(.system(size:12)).foregroundStyle(Color.secondaryWhite)
                    }
                    Spacer()
                    Button {m.tracksOpen.toggle()} label:{
                        Label("Titelliste",systemImage:"music.note.list").font(.system(size:13,weight:.medium)).padding(.horizontal,14).frame(height:36).background(.white.opacity(0.09),in:Capsule())
                    }.buttonStyle(.plain)
                    .popover(isPresented:$m.tracksOpen,arrowEdge:.top) {
                        Tracks(m:m,album:album,tint:tint)
                            .frame(width:460,height:CGFloat(106+35*min(album.songs.count,11)))
                            .preferredColorScheme(.dark)
                            .onExitCommand {m.tracksOpen=false}
                    }
                    Button{m.play(album.songs[0],in:album.songs)}label:{
                        Label("Abspielen",systemImage:"play.fill").font(.system(size:13,weight:.bold)).padding(.horizontal,16).frame(height:36).foregroundStyle(.black).background(tint,in:Capsule())
                    }.buttonStyle(.plain)
                }.padding(.horizontal,24).frame(height:48)
            }.padding(.vertical,14)
        }
    }
}
struct Poster:View {
    @ObservedObject var m:Model
    let s:Song,theme:Theme
    var vinyl:some View {
        ZStack{
            Circle().fill(AngularGradient(colors:[.black,Color(0x454451),.black,Color(0x18181e),.black,Color(0x484753),.black],center:.center))
            ForEach(0..<16){i in Circle().inset(by:CGFloat(i)*2.1).stroke(.white.opacity(0.11),lineWidth:0.65)}
            Circle().fill(theme.light).scaleEffect(0.35)
            Circle().fill(.black).scaleEffect(0.06)
        }
    }
    var mode:some View {
        Menu {
            Button("Automatischer Wechsel"){m.mode = -1}
            ForEach(scenes.indices,id:\.self){i in Button(scenes[i]){m.mode=i}}
        }label:{
            Label(m.mode<0 ? "Automatik":scenes[m.mode],systemImage:"sparkles").font(.system(size:12,weight:.medium))
        }.menuStyle(.borderlessButton).fixedSize().padding(.horizontal,12).padding(.vertical,7).background(.white.opacity(0.08),in:Capsule())
    }
    var body:some View {
        GeometryReader {geo in
            let side=min(142,geo.size.height*0.215,geo.size.width*0.32)
            ZStack(alignment:.top){
                Color(0x08080c)
                Light(m:m,theme:theme,s:s).frame(height:geo.size.height*(m.immersive ? 1:0.66))
                VStack(alignment:.leading,spacing:0){
                    HStack{
                        Image(systemName:"waveform").foregroundStyle(theme.light)
                        Text(m.genre.isEmpty ? "PRISMA":m.genre.uppercased()).font(.system(size:11,weight:.bold)).tracking(1.7).lineLimit(1)
                        Spacer()
                        mode
                        Glyph(m.immersive ? "arrow.down.right.and.arrow.up.left":"arrow.up.left.and.arrow.down.right","Bühne umschalten",15){m.immersive.toggle()}
                    }
                    Spacer()
                    if !m.immersive {
                        HStack(alignment:.bottom){
                            ZStack(alignment:.leading){
                                vinyl.frame(width:side*0.97,height:side*0.97).offset(x:side*0.53)
                                Cover(song:s).frame(width:side,height:side).clipShape(RoundedRectangle(cornerRadius:4)).overlay(RoundedRectangle(cornerRadius:4).stroke(.white.opacity(0.16))).shadow(color:.black.opacity(0.6),radius:9,x:5)
                            }
                            Spacer()
                            Text(s.year).font(.system(size:15,weight:.regular,design:.monospaced)).foregroundStyle(Color.secondaryWhite)
                            Glyph(m.favorites.contains(s.id) ? "heart.fill":"heart","Favorit umschalten",21){m.star(s)}.foregroundStyle(theme.light)
                        }.padding(.bottom,12)
                    }
                    Text(s.title).font(.system(size:m.immersive ? 32:51,weight:.heavy)).tracking(-1.7).lineLimit(2).minimumScaleFactor(0.44)
                    Button(s.artist){m.focus(s);m.query="";m.favoritesOnly=false;m.immersive=false;m.tracksOpen=false}.buttonStyle(.plain).font(.system(size:22,weight:.medium)).foregroundStyle(theme.light).lineLimit(1)
                    if !m.immersive {Text(s.album).font(.system(size:14)).foregroundStyle(Color.secondaryWhite).lineLimit(1).padding(.top,5)}
                }.padding(24)
            }.frame(width:geo.size.width,height:geo.size.height)
        }.clipShape(RoundedRectangle(cornerRadius:22)).overlay(RoundedRectangle(cornerRadius:22).stroke(.white.opacity(0.09)))
    }
}
