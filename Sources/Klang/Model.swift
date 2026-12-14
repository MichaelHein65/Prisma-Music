import SwiftUI
import AVFoundation
let musicRoot=FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Music/Music/Media.localized/Music")
let folder=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("Prisma")
let indexURL=folder.appendingPathComponent("Library.json")
func clock(_ t:Double)->String {let s=t.isFinite ? max(0,Int(t)):0;return String(format:"%d:%02d",s/60,s%60)}
func seed(_ s:String)->Int {Int(s.utf8.reduce(UInt32(1)){($0 &* 31) &+ UInt32($1)})}
struct Song:Codable,Identifiable,Hashable {
    let path,artist,album,title,genre,year:String
    let duration:Double
    let num:Int
    var id:String {path}
    var url:URL {musicRoot.appendingPathComponent(path)}
    var search:String {"\(artist) \(album) \(title) \(genre)"}
}
struct Record:Identifiable {
    let name:String, songs:[Song]
    var id:String {songs[0].id}
    var year:String {songs.first{!$0.year.isEmpty}?.year ?? ""}
}
struct Artist:Identifiable {
    let name:String, albums:[Record], genre:String
    var id:String {name}
    var cover:Song {albums[0].songs[0]}
}
func prevalent(_ songs:[Song])->String {
    Dictionary(grouping:songs.map(\.genre).filter{!$0.isEmpty && $0 != "Other"},by:{$0}).max{$0.value.count<$1.value.count}?.key ?? ""
}
func group(_ songs:[Song])->[Artist] {
    Dictionary(grouping:songs,by:\.artist).map{artist,tracks in
        let albums=Dictionary(grouping:tracks,by:\.album).map{name,list in
            Record(name:name,songs:list.sorted{$0.path.localizedStandardCompare($1.path) == .orderedAscending})
        }.sorted{a,b in
            if a.name=="Unknown Album" || b.name=="Unknown Album" {return b.name=="Unknown Album" && a.name != b.name}
            return a.year == b.year ? a.name<b.name : a.year > b.year
        }
        return Artist(name:artist,albums:albums,genre:prevalent(tracks))
    }.sorted{$0.name.localizedStandardCompare($1.name) == .orderedAscending}
}
func scan(existing:[Song]) throws -> [Song] {
    let known=Dictionary(existing.map{($0.path,$0)},uniquingKeysWith:{a,_ in a})
    var result=[Song]()
    guard let files=FileManager.default.enumerator(at:musicRoot,includingPropertiesForKeys:nil,options:[.skipsHiddenFiles]) else {throw CocoaError(.fileReadNoPermission)}
    for case let u as URL in files where ["mp3","m4a","wav","aiff","flac","aac"].contains(u.pathExtension.lowercased()){
        let p=String(u.path.dropFirst(musicRoot.path.count+1))
        if let s=known[p],s.duration>0 {result.append(s);continue}
        autoreleasepool {
            let a=AVURLAsset(url:u)
            let meta=a.commonMetadata
            let old=known[p]
            let name=meta.first{$0.commonKey == .commonKeyTitle}?.stringValue
            let artist=p.components(separatedBy:"/").first ?? ""
            let genre=a.metadata.first{["TCON","©gen","gnre"].contains($0.key as? String ?? "")}?.stringValue
            let d=a.duration.seconds
            result.append(Song(path:p,artist:old?.artist ?? (artist=="AC_DC" ? "AC/DC":artist),album:old?.album ?? u.deletingLastPathComponent().lastPathComponent,title:old?.title ?? name ?? u.deletingPathExtension().lastPathComponent,genre:genre ?? old?.genre ?? "",year:old?.year ?? "",duration:d.isFinite ? d:0,num:old?.num ?? 0))
        }
    }
    guard !result.isEmpty else {throw CocoaError(.fileNoSuchFile)}
    try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
    try JSONEncoder().encode(result).write(to:indexURL,options:.atomic)
    return result
}
final class Model:ObservableObject {
    let deck=Deck()
    @Published var library=[Artist](); @Published var songs=[Song]()
    @Published var current:Song?; @Published var selected=""; @Published var albumID=""; @Published var playing=false; var time=0.0; @Published var duration=0.0
    @Published var query=""; @Published var favoritesOnly=false; @Published var shuffle=false; @Published var loop=0; @Published var mode = -1; @Published var immersive=false
    @Published var favorites=Set(UserDefaults.standard.stringArray(forKey:"stars") ?? [])
    @Published var error=""; @Published var loading=true; @Published var volume=0.55
    @Published var queue=[Song]()
    var timer:Timer?
    @Published var tracksOpen=false
    var artist:Artist? {library.first{$0.name==selected}}
    var album:Record? {artist?.albums.first{$0.id==albumID}}
    var genre:String {
        guard let s=current else{return ""}
        if !s.genre.isEmpty && s.genre != "Other" {return s.genre}
        guard let a=library.first(where:{$0.name==s.artist}) else{return ""}
        let g=prevalent(a.albums.first{$0.name==s.album}?.songs ?? [])
        return g.isEmpty ? a.genre:g
    }
    init(){
        deck.node.volume=Float(volume)
        deck.ended={[weak self] in self?.next(auto:true)}
        timer=Timer.scheduledTimer(withTimeInterval:0.25,repeats:true){[weak self] _ in
            if let self,self.playing {self.time=self.deck.position}
        }
        reload(false)
    }
    func reload(_ update:Bool){
        loading=true
        DispatchQueue.global(qos:.userInitiated).async {
            do {
                var list=(try? JSONDecoder().decode([Song].self,from:Data(contentsOf:indexURL))) ?? []
                if update || list.isEmpty {list=try scan(existing:list)}
                let artists=group(list), entries=list
                DispatchQueue.main.async {
                    self.songs=entries;self.library=artists;self.loading=false
                    let saved=UserDefaults.standard.string(forKey:"last")
                    if self.current == nil,let s=entries.first(where:{$0.path==saved}) ?? entries.first(where:{$0.artist=="Pink Floyd" && $0.title=="Time"}) ?? entries.first {
                        self.current=s;self.duration=s.duration;self.focus(s);self.queue=self.album?.songs ?? [s]
                    } else if let s=self.current {self.focus(s)}
                }
            } catch {DispatchQueue.main.async {self.loading=false;self.error=error.localizedDescription}}
        }
    }
    func focus(_ s:Song){selected=s.artist;albumID=artist?.albums.first{$0.name==s.album}?.id ?? ""}
    func star(_ s:Song){if !favorites.insert(s.path).inserted {favorites.remove(s.path)};UserDefaults.standard.set(Array(favorites),forKey:"stars")}
    func play(_ s:Song,in list:[Song]?=nil){
        if let list {queue=list}
        current=s; time=0;duration=s.duration; playing=false
        do {try deck.load(s.url);duration=deck.duration;playing=true;UserDefaults.standard.set(s.path,forKey:"last")}
        catch {self.error="„\(s.title)“ konnte nicht geöffnet werden. \(error.localizedDescription)"}
    }
    func toggle(){
        guard let s=current else{return}
        if playing {time=deck.position;deck.node.pause();playing=false}
        else if deck.file == nil {play(s)}
        else {do{try deck.resume();playing=true}catch{self.error=error.localizedDescription}}
    }
    func seek(_ t:Double){
        if deck.file==nil,let s=current {play(s)}
        do {try deck.seek(t,play:playing);time=t}catch{self.error=error.localizedDescription}
    }
    func next(_ delta:Int=1,auto:Bool=false){
        guard let s=current,let i=queue.firstIndex(of:s) else{return}
        if auto && loop==2 {play(s);return}
        if delta<0 && time>4 {seek(0);return}
        if shuffle,queue.count>1,let pick=queue.filter({$0 != s}).randomElement(){play(pick);return}
        if auto && loop==0 && i+1==queue.count {playing=false;seek(0);return}
        play(queue[(i+delta+queue.count)%queue.count])
    }
}
