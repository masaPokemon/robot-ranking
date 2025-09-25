import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'サイト構成アプリ',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => HomePage(),
        '/new_robot': (context) => const NewRobotPage(),
        '/register_data': (context) => const RegisterDataPage(),
        '/manage_data': (context) => const ManageDataPage(),
        '/edit_data': (context) => const EditDataPage(),
      },
    );
  }
}

// 1ページ目: ランキング（順位更新付き）
class HomePage extends StatefulWidget {
  HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  // 全ロボットのデータを管理するリスト
  final List<Map<String, dynamic>> _allScores = [
    {'name': 'ロボット1', 'score': 40.10},
    {'name': 'ロボット2', 'score': 39.15},
    {'name': 'ロボット3', 'score': 35.10},
    {'name': 'ロボット4', 'score': 33.10},
    {'name': 'ロボット5', 'score': 30.00},
    {'name': 'ロボット6', 'score': 28.50}, // 6位以下のデータを追加
    {'name': 'ロボット7', 'score': 25.00},
  ];

  // トップ5とその他のスコアを保持するリスト
  List<Map<String, dynamic>> _top5Scores = [];
  List<Map<String, dynamic>> _otherScores = [];
  List<Map<String, dynamic>> _newlyAddedScores = [];
  // スコアをトップ5とそれ以外に分ける
  void _splitScores() {
    _allScores.sort((a, b) => (b['score'] as double).compareTo(a['score'] as double));
    for (int i = 0; i < _allScores.length; i++) {
      _allScores[i]['rank'] = i + 1;
    }
    print(_top5Scores);
    _top5Scores = _allScores.length >= 5 ? _allScores.sublist(0, 5) : List.from(_allScores);
    print(_top5Scores);
    _newlyAddedScores = _allScores.length > 5 ? _allScores.sublist(5) : [];
    setState(() {
    });
  }

  // 新しいロボットを追加
  void _addNewRobot(data) {
    final newRobot = {
      'name': data['nickname'] ?? '新規ロボット', // 新しいロボットの名前
      'score': data['score'] ?? 0, // 新しいスコア（5位以下のデモ用）
    };
    
    // 全リストに新しいロボットを追加
    _allScores.add(newRobot);

    // 古いトップ5のリストを保存
    final oldTop5 = List<Map<String, dynamic>>.from(_top5Scores);

    // リストを再分割
    _splitScores();

    // 次のフレームでアニメーションをトリガー
    SchedulerBinding.instance.addPostFrameCallback((_) {
      // 新しいロボットがトップ5に入った場合
      if (_top5Scores.contains(newRobot)) {
        final newIndex = _top5Scores.indexOf(newRobot);
        _listKey.currentState!.insertItem(newIndex, duration: const Duration(milliseconds: 500));
        
        // 既存のトップ5が押し出された場合、それを削除
        if (oldTop5.length == 5) {
          _listKey.currentState!.removeItem(
            5,
            (context, animation) => const SizedBox.shrink(),
            duration: const Duration(milliseconds: 500),
          );
        }
      } else {
        // 新しいロボットがトップ5に入らない場合
        // "その他のランキング"に新しいロボットのみ表示
        setState(() {
          _otherScores = [newRobot];
        });
      }
    });
  }


  @override
  void initState() {
    super.initState();
    _splitScores();
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromRGBO(255, 222, 235, 247),
      appBar: AppBar(
        toolbarHeight: 80.0,
        backgroundColor: const Color.fromARGB(255, 0, 176, 240),
        title: const Text(
          'スコアランキング',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            color: const Color.fromARGB(255, 0, 176, 240),
            onPressed: () async {
              final result = await Navigator.pushNamed(context, '/register_data');
              if (result != null) {
                setState(() {
                  _addNewRobot(result);
                });
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // トップ5ランキング表示
            AnimatedList(
              key: _listKey,
              initialItemCount: _top5Scores.length,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index, animation) {
                final item = _top5Scores[index];
                return SlideTransition(
                  position: animation.drive(
                    Tween<Offset>(
                      begin: const Offset(0, 1),
                      end: Offset.zero,
                    ),
                  ),
                  child: _buildScoreCard(item,index),
                );
              },
            ),
            
            // 5位以下がリストに存在する場合にのみ表示
            if (_otherScores.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                child: Text('New!!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red)),
              ),
              ListView.builder(
                itemCount: _otherScores.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  
                  final item = _otherScores[index];
                  return _buildScoreCard(item,index);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildScoreCard(Map<String, dynamic> item, int index) {
    // 5位以下のアイテムはスワイプ削除不可にする
    bool isDismissible = index < 5;
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      child:Dismissible(
          key: Key(item["name"]),
          direction: isDismissible ? DismissDirection.endToStart : DismissDirection.none, // 5位以内のみスワイプ可能
          onDismissed: (direction) {
            // スワイプ削除時に全リストから該当アイテムを削除
            _allScores.removeWhere((element) => element['name'] == item['name']);
            
            // リストを再構築
            _splitScores();
            
            // アニメーションを伴ってアイテムを削除
            _listKey.currentState!.removeItem(
              index,
              (context, animation) => const SizedBox.shrink(),
              duration: const Duration(milliseconds: 500)
            );
            SchedulerBinding.instance.addPostFrameCallback((_) {
              if (_top5Scores.length == 5) {
                _listKey.currentState!.insertItem(4, duration: const Duration(milliseconds: 300));
              } 
            });

            // 削除後の再描画
            setState(() {});
          },
          child:  Card(
        color: const Color.fromARGB(255, 165, 194, 227),
          child: ListTile(
          leading: CircleAvatar(
            backgroundColor: item['rank'] == 1
                ? const Color.fromARGB(255, 245, 194, 66)
                : item['rank'] == 2
                    ? const Color.fromARGB(255, 201, 201, 201)
                    : item['rank'] == 3
                        ? const Color.fromARGB(255, 222, 131, 68)
                        : const Color.fromARGB(255, 231, 230, 230),
            radius: 25,
            child: Text('${item['rank']}'),
          ),
          title: Text('${item['name']}'),
          subtitle: Text('スコア: ${item['score']}'),
        ),
      ),
    ));
  }
}

// 2ページ目: 新しいロボットが登録された時に表示されるページ
class NewRobotPage extends StatelessWidget {
  const NewRobotPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New!!'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const <Widget>[
            SizedBox(height: 20),
            Text(
              '新しいロボットが登録されました！',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            Text(
              'ニックネーム: 新規ロボット',
              style: TextStyle(fontSize: 16),
            ),
            Text(
              'スコア: 00.00',
              style: TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}

// 3ページ目: データを登録するページ
class RegisterDataPage extends StatefulWidget {
  const RegisterDataPage({super.key});

  @override
  State<RegisterDataPage> createState() => _RegisterDataPageState();
}

class _RegisterDataPageState extends State<RegisterDataPage> {
  Map data = {};
  String nickname = '';
  double score = 0;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 80.0,
        backgroundColor: const Color.fromARGB(255, 0, 176, 240),
        title: const Text('登録'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: <Widget>[
            TextField(
              decoration: const InputDecoration(
                labelText: 'ニックネーム',
              ),
              onChanged: (value) {
                nickname = value;
              },
            ),
            const SizedBox(height: 20),
            TextField(
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'スコア',
              ),
              onChanged: (value) {
                score = double.tryParse(value) ?? 0;
              },
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                data = {
                  'nickname': nickname,
                  'score': score,
                };
                setState(() {
                  Navigator.pop(context, data);
                });
              },
              child: const Text('登録'),
            ),
          ],
        ),
      ),
    );
  }
}

// 4ページ目: 管理画面
class ManageDataPage extends StatelessWidget {
  const ManageDataPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('管理'),
      ),
      body: ListView.builder(
        itemCount: 5,
        itemBuilder: (context, index) {
          return ListTile(
            title: Text('ロボット${index + 1}'),
            subtitle: Text('スコア: ${40.10 - index * 1.5}'),
            trailing: IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: () {
                Navigator.pushNamed(context, '/edit_data');
              },
            ),
          );
        },
      ),
    );
  }
}

// 5ページ目: データを編集するページ
class EditDataPage extends StatelessWidget {
  const EditDataPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('データ編集'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: <Widget>[
            const TextField(
              decoration: InputDecoration(
                labelText: 'ニックネーム',
              ),
            ),
            const SizedBox(height: 20),
            const TextField(
              decoration: InputDecoration(
                labelText: 'スコア',
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('再登録'),
            ),
          ],
        ),
      ),
    );
  }
}
          
