param([string]$In, [string]$Out, [switch]$HeaderOnly)
$cs = @"
using System; using System.IO; using System.IO.Compression; using System.Text; using System.Collections.Generic; using System.Globalization;
public static class OffFilter {
  static string Esc(string s){ var sb=new StringBuilder(); foreach(char c in s){ if(c=='"'||c=='\\'){sb.Append('\\');sb.Append(c);} else if(c<32){} else if(c=='<'){sb.Append("\\u003c");} else sb.Append(c);} return sb.ToString(); }
  static double Num(string s){ double d; if(double.TryParse(s, NumberStyles.Float, CultureInfo.InvariantCulture, out d) && !double.IsNaN(d) && !double.IsInfinity(d)) return d; return -1; }
  static string F(double d){ if(d<0) return "0"; return Math.Round(d,1).ToString(CultureInfo.InvariantCulture); }
  static string Clean(string s){ s=s.Trim(); while(s.Contains("  ")) s=s.Replace("  "," "); return s; }
  static string[][] BR = new string[][]{
    new[]{" migros"," m-classic"," m classic"," m-budget"," m budget"," anna's best"," annas best"," sélection"," selection migros"," aproz"," frey "," chocolat frey"," delisa"," léger"," v-love"," v love"," bio migros"," migros bio"," farmer "," micarna"," elsa"," jowa"," bischofszell"," midor"," excelsior"," m-dessert"," cornatur"},
    new[]{" coop"," naturaplan"," qualité & prix"," qualite & prix"," prix garantie"," betty bossi"," fine food"," karma "," free from"," plant power"," jamadu"," halba"," pastinella"," chirat"," naturafarm"," okk "," ünique"},
    new[]{" lidl"," milbona"," cien "," deluxe"," freeway"," crownfield"," alesto"," chef select"," pilos"," vemondo"," solevita"," combino"," kania"," snack day"," favorina"," gold ocean"," fin carré"," fin carre"," j.d. gross"," trattoria alfredo"," lovilio"," nixe"," ocean sea"," dulano"," bellarom"," perlenbacher"," tastino"," mcennedy"," rivercote"," eridanous"," italiamo"," baresa"," sol & mar"," linessa"," freshona"," envia"," vitasia"," next level"," biotrend"," harvest basket"," sondey"," culinea"," pikok"," lord nelson"," grafschafter"," realvalley"},
    new[]{" aldi"," milfina"," gut bio"," moser roth"," choceur"," lyttos"," cucina nobile"," golden bridge"," nur nur natur"," retour aux sources"," milsani"," gartenkrone"," rio d'oro"," the deli"," just veg"," knusperone"," knusper one"," sweet valley"," ombra"," biscotto"," asia green garden"," bio aldi"," wonnemeyer"},
    new[]{" denner"},
    new[]{" volg"},
    new[]{" manor"},
    new[]{" spar "," spar,"},
    new[]{" globus"},
    new[]{" landi"," agri natura"}
  };
  public static string Header(string path){ using(var gz=new GZipStream(File.OpenRead(path),CompressionMode.Decompress)) using(var r=new StreamReader(gz,Encoding.UTF8)) return r.ReadLine(); }
  public static string Run(string path, string outPath){
    var stores = new string[]{"migros","coop","lidl","aldi","denner","volg","manor","spar","globus","landi"};
    using(var gz=new GZipStream(File.OpenRead(path),CompressionMode.Decompress))
    using(var r=new StreamReader(gz,Encoding.UTF8,false,1<<20))
    using(var w=new StreamWriter(outPath,false,new UTF8Encoding(false))){
      var h=r.ReadLine().Split('\t'); var ix=new Dictionary<string,int>(); for(int i=0;i<h.Length;i++) ix[h[i]]=i;
      Func<string,int> I = n => ix.ContainsKey(n)?ix[n]:-1;
      int cCode=I("code"),cName=I("product_name"),cBrand=I("brands"),cStores=I("stores"),cCountries=I("countries_en"),cKcal=I("energy-kcal_100g"),cKj=I("energy_100g"),
          cP=I("proteins_100g"),cC=I("carbohydrates_100g"),cF=I("fat_100g"),cSug=I("sugars_100g"),cFib=I("fiber_100g"),cSalt=I("salt_100g"),cSat=I("saturated-fat_100g"),
          cServ=I("serving_quantity"),cQty=I("quantity"),cNs=I("nutriscore_grade"),cScans=I("unique_scans_n");
      w.Write("window.CH_PRODUCTS=[\n"); var seen=new HashSet<string>(); long lines=0; int kept=0; string line; bool first=true;
      while((line=r.ReadLine())!=null){
        lines++; var p=line.Split('\t'); if(p.Length<h.Length-5) continue;
        Func<int,string> G = c => (c>=0&&c<p.Length)?p[c]:"";
        string countries=G(cCountries).ToLowerInvariant(), st=G(cStores).ToLowerInvariant();
        int mask=0; for(int k=0;k<stores.Length;k++) if(st.Contains(stores[k])) mask|=1<<k;
        string br=" "+G(cBrand).ToLowerInvariant().Replace(","," , ")+" ";
        int bmask=0; for(int k=0;k<BR.Length;k++) foreach(var b in BR[k]) if(br.Contains(b)){ bmask|=1<<k; break; }
        bool swiss=countries.Contains("switzerland");
        bool dach=countries.Contains("germany")||countries.Contains("austria");
        if(!swiss){
          // Ausserhalb CH: nur Swiss-Laden-Tags, eindeutig schweizerische Marken (Migros/Denner/Volg/Landi) oder Lidl/Aldi-Eigenmarken aus DE/AT
          bool keep=(mask&(1|2|16|32|64|512))!=0 || (bmask&(1|16|32|512))!=0 || (dach&&(bmask&(4|8))!=0);
          if(!keep) continue;
          if((mask&2)==0) bmask&=~2; if(!dach) bmask&=~(4|8);
        }
        mask|=bmask;
        string code=G(cCode).Trim(), name=Clean(G(cName)); if(code.Length<6||name.Length<2||name.Length>120) continue;
        double kcal=Num(G(cKcal)); if(kcal<0){ double kj=Num(G(cKj)); if(kj>=0) kcal=kj/4.184; }
        double pr=Num(G(cP)),cb=Num(G(cC)),ft=Num(G(cF));
        if(kcal<0||kcal>950||pr<0&&cb<0&&ft<0) continue; if(pr>100||cb>100||ft>100) continue;
        if(!seen.Add(code)) continue;
        string brand=Clean(G(cBrand).Split(',')[0]); if(brand.Length>40) brand=brand.Substring(0,40);
        double serv=Num(G(cServ)); if(serv>2000) serv=-1; string qty=Clean(G(cQty)); if(qty.Length>20) qty="";
        double scans=Num(G(cScans));
        w.Write((first?"":",\n")+"[\""+Esc(code)+"\",\""+Esc(name)+"\",\""+Esc(brand)+"\","+mask+","+Math.Round(kcal)+","+F(pr)+","+F(cb)+","+F(ft)+","+F(Num(G(cSug)))+","+F(Num(G(cFib)))+","+F(Num(G(cSalt)))+","+F(Num(G(cSat)))+","+(serv>0?F(serv):"0")+",\""+Esc(qty)+"\",\""+Esc(G(cNs).Length==1?G(cNs):"")+"\","+(scans>0?(long)scans:0)+"]");
        first=false; kept++;
      }
      w.Write("\n];\n");
      return "lines="+lines+" kept="+kept;
    }
  }
}
"@
Add-Type -TypeDefinition $cs -Language CSharp
if($HeaderOnly){ [OffFilter]::Header($In) -split "`t" | Select-String -Pattern 'code|product_name$|brands$|stores$|countries_en|energy|proteins_100g|carbohydrates_100g|^fat_100g|sugars_100g|fiber_100g|salt_100g|saturated-fat_100g|serving_quantity|^quantity|nutriscore_grade|unique_scans' | % { $_.Line } }
else { [OffFilter]::Run($In, $Out) }

