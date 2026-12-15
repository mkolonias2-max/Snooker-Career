using UnityEngine;
using System.Collections.Generic;

namespace SnookerCareer.UnityMatch
{
    // Real Unity scene and input, not a rendered mock-up. This standalone scene
    // exercises the new shot engine; career integration remains disabled.
    public sealed class MatchPractice : MonoBehaviour
    {
        readonly PlanarTable table=new PlanarTable();
        readonly List<GameObject> balls=new List<GameObject>();
        Camera eye;
        GameObject cue;
        LineRenderer[] guides=new LineRenderer[6];
        Material cloth,wood,rail,metal,white;
        Vector2 direction=Vector2.right,spin;
        float power=2.2f,accumulator;
        bool overhead,dragging;
        Vector2 dragStart;
        string status="Practice • aim and strike";
        GUIStyle title,control;
        static readonly Color[] Colours={Color.white,new Color(.72f,.025f,.055f),new Color(.97f,.77f,.04f),new Color(.04f,.46f,.17f),new Color(.33f,.14f,.07f),new Color(.03f,.25f,.76f),new Color(.94f,.36f,.59f),new Color(.025f,.027f,.035f)};
        Material Surface(Color c,float smooth,float metallic=0)
        {
            var shader=Shader.Find("Standard");
            if(shader==null)shader=Shader.Find("Unlit/Color");
            var m=new Material(shader){color=c};m.SetFloat("_Glossiness",smooth);m.SetFloat("_Metallic",metallic);return m;
        }
        GameObject Shape(PrimitiveType type,string name,Vector3 position,Vector3 scale,Material material)
        {
            var obj=GameObject.CreatePrimitive(type);obj.name=name;obj.transform.SetParent(transform);
            obj.transform.localPosition=position;obj.transform.localScale=scale;
            obj.GetComponent<Renderer>().sharedMaterial=material;Destroy(obj.GetComponent<Collider>());return obj;
        }
        GameObject Box(string n,Vector3 p,Vector3 scale,Material m)=>Shape(PrimitiveType.Cube,n,p,scale,m);
        Vector3 Pos(Vector2 p,float h)=>new Vector3(p.x,h,p.y);
        void Start()
        {
            Screen.orientation=ScreenOrientation.LandscapeLeft;
            Application.targetFrameRate=60;
            RenderSettings.ambientLight=new Color(.55f,.57f,.60f);
            cloth=Surface(new Color(.025f,.29f,.135f),.10f);
            wood=Surface(new Color(.29f,.115f,.047f),.74f);
            rail=Surface(new Color(.025f,.19f,.09f),.21f);
            metal=Surface(new Color(.73f,.52f,.22f),.65f,.7f);
            white=Surface(new Color(.88f,.88f,.75f),.3f);
            Box("Cloth",new Vector3(0,-.038f,0),new Vector3(3.57f,.076f,1.78f),cloth);
            Box("Cabinet",new Vector3(0,-.17f,0),new Vector3(3.92f,.24f,2.1f),wood);
            Box("Floor",new Vector3(0,-.86f,0),new Vector3(13,.08f,10),Surface(new Color(.07f,.09f,.12f),.12f));
            foreach(float x in new[]{-1.42f,0f,1.42f})foreach(float z in new[]{-.73f,.73f}){
                Shape(PrimitiveType.Cylinder,"Turned leg",new Vector3(x,-.56f,z),new Vector3(.20f,.23f,.20f),wood);
                Shape(PrimitiveType.Cylinder,"Brass foot",new Vector3(x,-.79f,z),new Vector3(.24f,.025f,.24f),metal);
            }
            foreach(float side in new[]{-1f,1f}){
                foreach(float x in new[]{-.89f,.89f}){
                    Box("Rail",new Vector3(x,.015f,side*.98f),new Vector3(1.63f,.12f,.16f),wood);
                    Box("Cushion",new Vector3(x,.022f,side*.9f),new Vector3(1.63f,.065f,.06f),rail);
                }
                Box("End rail",new Vector3(side*1.87f,.015f,0),new Vector3(.16f,.12f,1.57f),wood);
                Box("End cushion",new Vector3(side*1.79f,.022f,0),new Vector3(.06f,.065f,1.57f),rail);
            }
            foreach(var p in table.Pockets)Shape(PrimitiveType.Cylinder,"Pocket",Pos(p,.002f),new Vector3(.132f,.003f,.132f),Surface(Color.black,.05f));
            Box("Baulk",new Vector3(-1.05f,.002f,0),new Vector3(.002f,.001f,1.7f),white);
            for(int i=0;i<60;i++){
                float angle=Mathf.PI*.5f+Mathf.PI*(i+.5f)/60;
                var arc=Box("D",new Vector3(-1.05f+Mathf.Cos(angle)*.292f,.002f,Mathf.Sin(angle)*.292f),new Vector3(.016f,.001f,.002f),white);
                arc.transform.rotation=Quaternion.Euler(0,-angle*Mathf.Rad2Deg-90,0);
            }
            var key=new GameObject("Key light").AddComponent<Light>();key.type=LightType.Directional;key.intensity=1.15f;key.shadows=LightShadows.Soft;key.transform.rotation=Quaternion.Euler(65,-25,0);
            foreach(float x in new[]{-1.1f,1.1f}){
                var lamp=new GameObject("Table light").AddComponent<Light>();lamp.type=LightType.Point;lamp.range=5;lamp.intensity=2.2f;lamp.transform.position=new Vector3(x,2.2f,0);
            }
            eye=new GameObject("Match camera").AddComponent<Camera>();eye.clearFlags=CameraClearFlags.SolidColor;eye.backgroundColor=new Color(.035f,.055f,.085f);eye.nearClipPlane=.025f;
            cue=Shape(PrimitiveType.Cylinder,"Cue",Vector3.zero,new Vector3(.016f,.66f,.016f),Surface(new Color(.70f,.45f,.22f),.7f));
            for(int i=0;i<guides.Length;i++){
                var g=new GameObject("Guide "+i).AddComponent<LineRenderer>();g.transform.SetParent(transform);g.positionCount=2;g.useWorldSpace=true;g.numCapVertices=6;
                g.material=new Material(Shader.Find("Sprites/Default")??Shader.Find("Unlit/Color"));
                g.startWidth=g.endWidth=i%2==0?.032f:.018f;guides[i]=g;
            }
            ResetRack();
        }
        void ResetRack()
        {
            table.Rack();foreach(var b in balls)Destroy(b);balls.Clear();
            foreach(var b in table.Balls)balls.Add(Shape(PrimitiveType.Sphere,"Ball "+b.value,Pos(b.Position,PlanarTable.R),Vector3.one*(PlanarTable.R*2),Surface(Colours[b.value],.88f)));
            direction=(table.Balls[7].Position-table.Balls[0].Position).normalized;spin=Vector2.zero;accumulator=0;status="Practice • aim and strike";Refresh();
        }
        void CameraPose()
        {
            eye.orthographic=overhead;eye.orthographicSize=1.35f;eye.fieldOfView=55;
            var p=table.Balls[0].Position;
            if(overhead){eye.transform.position=new Vector3(0,5,0);eye.transform.rotation=Quaternion.Euler(90,0,0);}
            else {eye.transform.position=Pos(p-direction*.68f,.27f);eye.transform.LookAt(Pos(p+direction*.36f,.027f));}
        }
        void Line(int index,Vector2 a,Vector2 b,Color c)
        {
            for(int layer=0;layer<2;layer++){
                var g=guides[index*2+layer];g.enabled=(b-a).sqrMagnitude>.000025f;
                g.startColor=g.endColor=layer==0?new Color(.015f,.025f,.04f):c;
                g.SetPosition(0,Pos(a,layer==0?.009f:.013f));g.SetPosition(1,Pos(b,layer==0?.009f:.013f));
            }
        }
        void Refresh()
        {
            for(int i=0;i<balls.Count;i++){balls[i].SetActive(table.Balls[i].live);balls[i].transform.position=Pos(table.Balls[i].Position,PlanarTable.R);}
            bool ready=!table.Moving&&table.Balls[0].live;cue.SetActive(ready);
            if(!ready){foreach(var g in guides)g.enabled=false;return;}
            CameraPose();
            Vector2 p=table.Balls[0].Position;Vector2 lateral=new Vector2(-direction.y,direction.x)*spin.x*PlanarTable.R*.82f;
            cue.transform.position=Pos(p-direction*.70f+lateral,PlanarTable.R+spin.y*PlanarTable.R*.82f);
            cue.transform.rotation=Quaternion.FromToRotation(Vector3.up,Pos(direction,0));
            var a=table.Aim(direction,power,spin.y);Line(0,a.start,a.contact,new Color(1,.82f,.16f));
            if(a.target>=0){Line(1,a.contact,a.whiteEnd,Color.white);Line(2,a.objectStart,a.objectEnd,Color.cyan);}
            else for(int i=2;i<6;i++)guides[i].enabled=false;
        }
        void Update()
        {
            if(table.Moving){
                accumulator+=Mathf.Min(Time.deltaTime,.08f);int steps=0;
                while(accumulator>=PlanarTable.Dt&&table.Moving&&steps++<120){table.Step();accumulator-=PlanarTable.Dt;}
                Refresh();
                if(!table.Moving){status="Contact: "+(table.FirstHit<0?"none":table.Balls[table.FirstHit].value.ToString())+" • potted "+table.Sunk.Count;if(!table.Balls[0].live)status+=" • scratch: reset rack";}
                return;
            }
            // Use one unified pointer for Android and desktop. GUI control zones
            // are excluded so changing power/spin cannot move the aim.
            Vector2 point;bool down,held,up;
            if(Input.touchCount>0){var t=Input.GetTouch(0);point=t.position;down=t.phase==TouchPhase.Began;held=t.phase==TouchPhase.Moved||t.phase==TouchPhase.Stationary;up=t.phase==TouchPhase.Ended||t.phase==TouchPhase.Canceled;}
            else {point=Input.mousePosition;down=Input.GetMouseButtonDown(0);held=Input.GetMouseButton(0);up=Input.GetMouseButtonUp(0);}
            var ui=new Vector2(point.x*1280/Screen.width,(Screen.height-point.y)*720/Screen.height);
            if(down){dragging=ui.x>175&&ui.x<1080&&ui.y>90&&ui.y<600;dragStart=point;if(dragging&&overhead)AimAt(point);}
            if(held&&dragging){if(overhead)AimAt(point);else {float dx=(point.x-dragStart.x)*1280/Screen.width;float a=dx*.0035f;direction=new Vector2(direction.x*Mathf.Cos(a)-direction.y*Mathf.Sin(a),direction.x*Mathf.Sin(a)+direction.y*Mathf.Cos(a));}dragStart=point;Refresh();}
            if(up)dragging=false;
        }
        void AimAt(Vector2 point)
        {
            var ray=eye.ScreenPointToRay(point);
            if(new Plane(Vector3.up,new Vector3(0,PlanarTable.R,0)).Raycast(ray,out float distance)){
                var hit=ray.GetPoint(distance);var d=new Vector2(hit.x,hit.z)-table.Balls[0].Position;
                if(d.sqrMagnitude>.0001f)direction=d.normalized;
            }
        }
        void OnGUI()
        {
            if(eye==null)return;
            GUI.matrix=Matrix4x4.TRS(Vector3.zero,Quaternion.identity,new Vector3(Screen.width/1280f,Screen.height/720f,1));
            if(title==null){title=new GUIStyle(GUI.skin.label){fontSize=22,alignment=TextAnchor.MiddleCenter};control=new GUIStyle(GUI.skin.button){fontSize=21};}
            GUI.Box(new Rect(0,0,1280,82),"");
            GUI.Label(new Rect(0,0,1280,40),"SNOOKER CAREER  /  UNITY SHOT ENGINE",title);
            GUI.Label(new Rect(0,40,1280,38),status,title);
            if(GUI.Button(new Rect(14,86,150,52),overhead?"First person":"Overhead",control)){overhead=!overhead;CameraPose();Refresh();}
            if(!table.Moving){
                if(GUI.Button(new Rect(14,630,150,72),"Reset rack",control))ResetRack();
                if(table.Balls[0].live){
                    var old=GUI.backgroundColor;GUI.backgroundColor=new Color(1,.43f,.15f);
                    if(GUI.Button(new Rect(14,316,150,80),"STRIKE",control)){if(table.Strike(direction,power,spin.y,spin.x)){spin=Vector2.zero;accumulator=0;status="Shot in progress";Refresh();}}
                    GUI.backgroundColor=old;
                    if(GUI.Button(new Rect(710,630,145,60),"Aim −",control)){Rotate(-.006f);}
                    if(GUI.Button(new Rect(870,630,145,60),"Aim +",control)){Rotate(.006f);}
                    GUI.Label(new Rect(180,615,490,30),"Power "+power.ToString("0.00"),title);
                    var next=GUI.HorizontalSlider(new Rect(200,660,460,35),power,.25f,5f);
                    if(!Mathf.Approximately(next,power)){power=next;Refresh();}
                    DrawSpin();
                }
            }
        }
        void Rotate(float a){direction=new Vector2(direction.x*Mathf.Cos(a)-direction.y*Mathf.Sin(a),direction.x*Mathf.Sin(a)+direction.y*Mathf.Cos(a));Refresh();}
        void DrawSpin()
        {
            var rect=new Rect(1090,250,176,176);GUI.Box(new Rect(1080,215,196,260),"");
            GUI.Label(new Rect(1080,215,196,34),"CUE SPIN",title);
            var center=rect.center;var tex=Texture2D.whiteTexture;
            // Draw a circular selector using GUI strips; no imported assets needed.
            var old=GUI.color;GUI.color=new Color(.93f,.94f,.91f);
            for(int y=-84;y<=84;y+=2){float w=Mathf.Sqrt(84*84-y*y);GUI.DrawTexture(new Rect(center.x-w,center.y+y,w*2,2),tex);}
            GUI.color=Color.gray;GUI.DrawTexture(new Rect(center.x-68,center.y,136,1),tex);GUI.DrawTexture(new Rect(center.x,center.y-68,1,136),tex);
            GUI.color=new Color(.75f,.08f,.1f);GUI.DrawTexture(new Rect(center.x+spin.x*68-6,center.y-spin.y*68-6,12,12),tex);GUI.color=old;
            var ev=Event.current;
            if((ev.type==EventType.MouseDown||ev.type==EventType.MouseDrag)&&rect.Contains(ev.mousePosition)){
                var o=(ev.mousePosition-center)/68;spin=Vector2.ClampMagnitude(new Vector2(o.x,-o.y),1);Refresh();ev.Use();
            }
            if(GUI.Button(new Rect(1100,430,155,40),"Centre",control)){spin=Vector2.zero;Refresh();}
        }
    }
}
