import 'dart:async';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';

/// TtsService — production final version.
///
/// Audio sources:
///   466 characters → bundled high-quality WAV files (espeak-ng + ffmpeg)
///   Everything else → Android native TTS via Kotlin channel
///
/// Key fix for "only first word plays":
///   Each WAV is played with a FRESH AudioPlayer instance, disposed after
///   completion. Reusing one AudioPlayer instance caused completion events
///   to fire incorrectly in audioplayers v6, breaking sequential playback.
class TtsService {
  static final TtsService _i = TtsService._();
  factory TtsService() => _i;
  TtsService._();

  static const _ch = MethodChannel('com.example.language_app/native');

  bool isPlaying = false;
  void Function()? onStart;
  void Function()? onDone;

  // ── Audio map — 466 characters ────────────────────────────────
  static const _map = <String, String>{
    '帮': 'audio/tones/ch_ba1ng.wav',
    '百': 'audio/tones/ch_ba3i.wav',
    '拜': 'audio/tones/ch_ba4i.wav',
    '半': 'audio/tones/ch_ba4n.wav',
    '棒': 'audio/tones/ch_ba4ng.wav',
    '抱': 'audio/tones/ch_ba4o.wav',
    '北': 'audio/tones/ch_be3i.wav',
    '背': 'audio/tones/ch_be4i.wav',
    '被': 'audio/tones/ch_be4i.wav',
    '笨': 'audio/tones/ch_be4n.wav',
    '病': 'audio/tones/ch_bi4ng.wav',
    '遍': 'audio/tones/ch_bia4n.wav',
    '便': 'audio/tones/ch_bia4n.wav',
    '不': 'audio/tones/ch_bu.wav',
    '长': 'audio/tones/ch_cha2ng.wav',
    '唱': 'audio/tones/ch_cha4ng.wav',
    '车': 'audio/tones/ch_che1.wav',
    '城': 'audio/tones/ch_che2ng.wav',
    '出': 'audio/tones/ch_chu1.wav',
    '春': 'audio/tones/ch_chu1n.wav',
    '船': 'audio/tones/ch_chua2n.wav',
    '床': 'audio/tones/ch_chua2ng.wav',
    '存': 'audio/tones/ch_cu2n.wav',
    '带': 'audio/tones/ch_da4i.wav',
    '到': 'audio/tones/ch_da4o.wav',
    '道': 'audio/tones/ch_da4o.wav',
    '的': 'audio/tones/ch_de.wav',
    '得': 'audio/tones/ch_de2.wav',
    '等': 'audio/tones/ch_de3ng.wav',
    '低': 'audio/tones/ch_di1.wav',
    '第': 'audio/tones/ch_di4.wav',
    '地': 'audio/tones/ch_di4.wav',
    '弟': 'audio/tones/ch_di4.wav',
    '订': 'audio/tones/ch_di4ng.wav',
    '点': 'audio/tones/ch_dia3n.wav',
    '电': 'audio/tones/ch_dia4n.wav',
    '东': 'audio/tones/ch_do1ng.wav',
    '冬': 'audio/tones/ch_do1ng.wav',
    '懂': 'audio/tones/ch_do3ng.wav',
    '读': 'audio/tones/ch_du2.wav',
    '堵': 'audio/tones/ch_du3.wav',
    '短': 'audio/tones/ch_dua3n.wav',
    '对': 'audio/tones/ch_dui4.wav',
    '多': 'audio/tones/ch_duo1.wav',
    '儿': 'audio/tones/ch_e2r.wav',
    '房': 'audio/tones/ch_fa2ng.wav',
    '饭': 'audio/tones/ch_fa4n.wav',
    '放': 'audio/tones/ch_fa4ng.wav',
    '飞': 'audio/tones/ch_fe1i.wav',
    '风': 'audio/tones/ch_fe1ng.wav',
    '父': 'audio/tones/ch_fu4.wav',
    '该': 'audio/tones/ch_ga1i.wav',
    '高': 'audio/tones/ch_ga1o.wav',
    '歌': 'audio/tones/ch_ge1.wav',
    '哥': 'audio/tones/ch_ge1.wav',
    '给': 'audio/tones/ch_ge3i.wav',
    '个': 'audio/tones/ch_ge4.wav',
    '各': 'audio/tones/ch_ge4.wav',
    '公': 'audio/tones/ch_go1ng.wav',
    '工': 'audio/tones/ch_go1ng.wav',
    '狗': 'audio/tones/ch_go3u.wav',
    '刮': 'audio/tones/ch_gua1.wav',
    '关': 'audio/tones/ch_gua1n.wav',
    '贵': 'audio/tones/ch_gui4.wav',
    '锅': 'audio/tones/ch_guo1.wav',
    '国': 'audio/tones/ch_guo2.wav',
    '过': 'audio/tones/ch_guo4.wav',
    '还': 'audio/tones/ch_ha2i.wav',
    '海': 'audio/tones/ch_ha3i.wav',
    '好': 'audio/tones/ch_ha3o.wav',
    '喝': 'audio/tones/ch_he1.wav',
    '河': 'audio/tones/ch_he2.wav',
    '和': 'audio/tones/ch_he2.wav',
    '很': 'audio/tones/ch_he3n.wav',
    '后': 'audio/tones/ch_ho4u.wav',
    '湖': 'audio/tones/ch_hu2.wav',
    '花': 'audio/tones/ch_hua1.wav',
    '欢': 'audio/tones/ch_hua1n.wav',
    '画': 'audio/tones/ch_hua4.wav',
    '话': 'audio/tones/ch_hua4.wav',
    '坏': 'audio/tones/ch_hua4i.wav',
    '换': 'audio/tones/ch_hua4n.wav',
    '回': 'audio/tones/ch_hui2.wav',
    '会': 'audio/tones/ch_hui4.wav',
    '火': 'audio/tones/ch_huo3.wav',
    '货': 'audio/tones/ch_huo4.wav',
    '机': 'audio/tones/ch_ji1.wav',
    '今': 'audio/tones/ch_ji1n.wav',
    '极': 'audio/tones/ch_ji2.wav',
    '几': 'audio/tones/ch_ji3.wav',
    '近': 'audio/tones/ch_ji4n.wav',
    '进': 'audio/tones/ch_ji4n.wav',
    '家': 'audio/tones/ch_jia1.wav',
    '间': 'audio/tones/ch_jia1n.wav',
    '脚': 'audio/tones/ch_jia3o.wav',
    '见': 'audio/tones/ch_jia4n.wav',
    '健': 'audio/tones/ch_jia4n.wav',
    '叫': 'audio/tones/ch_jia4o.wav',
    '接': 'audio/tones/ch_jie1.wav',
    '节': 'audio/tones/ch_jie2.wav',
    '姐': 'audio/tones/ch_jie3.wav',
    '借': 'audio/tones/ch_jie4.wav',
    '九': 'audio/tones/ch_jiu3.wav',
    '旧': 'audio/tones/ch_jiu4.wav',
    '就': 'audio/tones/ch_jiu4.wav',
    '开': 'audio/tones/ch_ka1i.wav',
    '康': 'audio/tones/ch_ka1ng.wav',
    '看': 'audio/tones/ch_ka4n.wav',
    '渴': 'audio/tones/ch_ke3.wav',
    '可': 'audio/tones/ch_ke3.wav',
    '苦': 'audio/tones/ch_ku3.wav',
    '困': 'audio/tones/ch_ku4n.wav',
    '宽': 'audio/tones/ch_kua1n.wav',
    '块': 'audio/tones/ch_kua4i.wav',
    '快': 'audio/tones/ch_kua4i.wav',
    '来': 'audio/tones/ch_la2i.wav',
    '懒': 'audio/tones/ch_la3n.wav',
    '老': 'audio/tones/ch_la3o.wav',
    '了': 'audio/tones/ch_le.wav',
    '冷': 'audio/tones/ch_le3ng.wav',
    '乐': 'audio/tones/ch_le4.wav',
    '累': 'audio/tones/ch_le4i.wav',
    '零': 'audio/tones/ch_li2ng.wav',
    '里': 'audio/tones/ch_li3.wav',
    '另': 'audio/tones/ch_li4ng.wav',
    '脸': 'audio/tones/ch_lia3n.wav',
    '两': 'audio/tones/ch_lia3ng.wav',
    '六': 'audio/tones/ch_liu4.wav',
    '路': 'audio/tones/ch_lu4.wav',
    '吗': 'audio/tones/ch_ma.wav',
    '猫': 'audio/tones/ch_ma1o.wav',
    '忙': 'audio/tones/ch_ma2ng.wav',
    '买': 'audio/tones/ch_ma3i.wav',
    '卖': 'audio/tones/ch_ma4i.wav',
    '慢': 'audio/tones/ch_ma4n.wav',
    '么': 'audio/tones/ch_me.wav',
    '没': 'audio/tones/ch_me2i.wav',
    '门': 'audio/tones/ch_me2n.wav',
    '每': 'audio/tones/ch_me3i.wav',
    '美': 'audio/tones/ch_me3i.wav',
    '妹': 'audio/tones/ch_me4i.wav',
    '们': 'audio/tones/ch_men.wav',
    '明': 'audio/tones/ch_mi2ng.wav',
    '米': 'audio/tones/ch_mi3.wav',
    '面': 'audio/tones/ch_mia4n.wav',
    '某': 'audio/tones/ch_mo3u.wav',
    '母': 'audio/tones/ch_mu3.wav',
    '拿': 'audio/tones/ch_na2.wav',
    '南': 'audio/tones/ch_na2n.wav',
    '难': 'audio/tones/ch_na2n.wav',
    '能': 'audio/tones/ch_ne2ng.wav',
    '您': 'audio/tones/ch_ni2n.wav',
    '你': 'audio/tones/ch_ni3.wav',
    '年': 'audio/tones/ch_nia2n.wav',
    '鸟': 'audio/tones/ch_nia3o.wav',
    '跑': 'audio/tones/ch_pa3o.wav',
    '胖': 'audio/tones/ch_pa4ng.wav',
    '朋': 'audio/tones/ch_pe2ng.wav',
    '票': 'audio/tones/ch_pia4o.wav',
    '请': 'audio/tones/ch_qi3ng.wav',
    '千': 'audio/tones/ch_qia1n.wav',
    '钱': 'audio/tones/ch_qia2n.wav',
    '前': 'audio/tones/ch_qia2n.wav',
    '歉': 'audio/tones/ch_qia4n.wav',
    '秋': 'audio/tones/ch_qiu1.wav',
    '去': 'audio/tones/ch_qu4.wav',
    '人': 'audio/tones/ch_re2n.wav',
    '热': 'audio/tones/ch_re4.wav',
    '三': 'audio/tones/ch_sa1n.wav',
    '山': 'audio/tones/ch_sha1n.wav',
    '少': 'audio/tones/ch_sha3o.wav',
    '上': 'audio/tones/ch_sha4ng.wav',
    '生': 'audio/tones/ch_she1ng.wav',
    '什': 'audio/tones/ch_she2n.wav',
    '时': 'audio/tones/ch_shi2.wav',
    '事': 'audio/tones/ch_shi4.wav',
    '市': 'audio/tones/ch_shi4.wav',
    '手': 'audio/tones/ch_sho3u.wav',
    '瘦': 'audio/tones/ch_sho4u.wav',
    '书': 'audio/tones/ch_shu1.wav',
    '树': 'audio/tones/ch_shu4.wav',
    '谁': 'audio/tones/ch_shui2.wav',
    '水': 'audio/tones/ch_shui3.wav',
    '睡': 'audio/tones/ch_shui4.wav',
    '说': 'audio/tones/ch_shuo1.wav',
    '司': 'audio/tones/ch_si1.wav',
    '送': 'audio/tones/ch_so4ng.wav',
    '酸': 'audio/tones/ch_sua1n.wav',
    '所': 'audio/tones/ch_suo3.wav',
    '她': 'audio/tones/ch_ta1.wav',
    '汤': 'audio/tones/ch_ta1ng.wav',
    '太': 'audio/tones/ch_ta4i.wav',
    '疼': 'audio/tones/ch_te2ng.wav',
    '踢': 'audio/tones/ch_ti1.wav',
    '听': 'audio/tones/ch_ti1ng.wav',
    '天': 'audio/tones/ch_tia1n.wav',
    '甜': 'audio/tones/ch_tia2n.wav',
    '跳': 'audio/tones/ch_tia4o.wav',
    '同': 'audio/tones/ch_to2ng.wav',
    '头': 'audio/tones/ch_to2u.wav',
    '腿': 'audio/tones/ch_tui3.wav',
    '退': 'audio/tones/ch_tui4.wav',
    '碗': 'audio/tones/ch_wa3n.wav',
    '网': 'audio/tones/ch_wa3ng.wav',
    '舞': 'audio/tones/ch_wu3.wav',
    '午': 'audio/tones/ch_wu3.wav',
    '新': 'audio/tones/ch_xi1n.wav',
    '心': 'audio/tones/ch_xi1n.wav',
    '喜': 'audio/tones/ch_xi3.wav',
    '兴': 'audio/tones/ch_xi4ng.wav',
    '虾': 'audio/tones/ch_xia1.wav',
    '香': 'audio/tones/ch_xia1ng.wav',
    '咸': 'audio/tones/ch_xia2n.wav',
    '想': 'audio/tones/ch_xia3ng.wav',
    '小': 'audio/tones/ch_xia3o.wav',
    '下': 'audio/tones/ch_xia4.wav',
    '夏': 'audio/tones/ch_xia4.wav',
    '现': 'audio/tones/ch_xia4n.wav',
    '向': 'audio/tones/ch_xia4ng.wav',
    '相': 'audio/tones/ch_xia4ng.wav',
    '校': 'audio/tones/ch_xia4o.wav',
    '些': 'audio/tones/ch_xie1.wav',
    '写': 'audio/tones/ch_xie3.wav',
    '谢': 'audio/tones/ch_xie4.wav',
    '学': 'audio/tones/ch_xue2.wav',
    '雪': 'audio/tones/ch_xue3.wav',
    '药': 'audio/tones/ch_ya4o.wav',
    '宜': 'audio/tones/ch_yi2.wav',
    '迎': 'audio/tones/ch_yi2ng.wav',
    '以': 'audio/tones/ch_yi3.wav',
    '易': 'audio/tones/ch_yi4.wav',
    '游': 'audio/tones/ch_yo2u.wav',
    '有': 'audio/tones/ch_yo3u.wav',
    '友': 'audio/tones/ch_yo3u.wav',
    '右': 'audio/tones/ch_yo4u.wav',
    '脏': 'audio/tones/ch_za1ng.wav',
    '早': 'audio/tones/ch_za3o.wav',
    '再': 'audio/tones/ch_za4i.wav',
    '在': 'audio/tones/ch_za4i.wav',
    '窄': 'audio/tones/ch_zha3i.wav',
    '找': 'audio/tones/ch_zha3o.wav',
    '站': 'audio/tones/ch_zha4n.wav',
    '照': 'audio/tones/ch_zha4o.wav',
    '着': 'audio/tones/ch_zhe.wav',
    '真': 'audio/tones/ch_zhe1n.wav',
    '者': 'audio/tones/ch_zhe3.wav',
    '这': 'audio/tones/ch_zhe4.wav',
    '知': 'audio/tones/ch_zhi1.wav',
    '中': 'audio/tones/ch_zho1ng.wav',
    '粥': 'audio/tones/ch_zho1u.wav',
    '祝': 'audio/tones/ch_zhu4.wav',
    '转': 'audio/tones/ch_zhua3n.wav',
    '自': 'audio/tones/ch_zi4.wav',
    '走': 'audio/tones/ch_zo3u.wav',
    '嘴': 'audio/tones/ch_zui3.wav',
    '昨': 'audio/tones/ch_zuo2.wav',
    '左': 'audio/tones/ch_zuo3.wav',
    '做': 'audio/tones/ch_zuo4.wav',
    '坐': 'audio/tones/ch_zuo4.wav',
    '作': 'audio/tones/ch_zuo4.wav',
    '啊': 'audio/tones/t1_a1.wav',
    '哎': 'audio/tones/t1_a1i.wav',
    '安': 'audio/tones/t1_a1n.wav',
    '肮': 'audio/tones/t1_a1ng.wav',
    '凹': 'audio/tones/t1_a1o.wav',
    '八': 'audio/tones/t1_ba1.wav',
    '擦': 'audio/tones/t1_ca1.wav',
    '插': 'audio/tones/t1_cha1.wav',
    '吃': 'audio/tones/t1_chi1.wav',
    '疵': 'audio/tones/t1_ci1.wav',
    '搭': 'audio/tones/t1_da1.wav',
    '鹅': 'audio/tones/t1_e1.wav',
    '诶': 'audio/tones/t1_e1i.wav',
    '恩': 'audio/tones/t1_e1n.wav',
    '鞥': 'audio/tones/t1_e1ng.wav',
    '鸸': 'audio/tones/t1_e1r.wav',
    '发': 'audio/tones/t1_fa1.wav',
    '噶': 'audio/tones/t1_ga1.wav',
    '哈': 'audio/tones/t1_ha1.wav',
    '呀': 'audio/tones/t1_ia1.wav',
    '烟': 'audio/tones/t1_ia1n.wav',
    '央': 'audio/tones/t1_ia1ng.wav',
    '妖': 'audio/tones/t1_ia1o.wav',
    '爷': 'audio/tones/t1_ie1.wav',
    '鸡': 'audio/tones/t1_ji1.wav',
    '咖': 'audio/tones/t1_ka1.wav',
    '拉': 'audio/tones/t1_la1.wav',
    '妈': 'audio/tones/t1_ma1.wav',
    '那': 'audio/tones/t1_na1.wav',
    '哦': 'audio/tones/t1_o1.wav',
    '欧': 'audio/tones/t1_o1u.wav',
    '趴': 'audio/tones/t1_pa1.wav',
    '七': 'audio/tones/t1_qi1.wav',
    '让': 'audio/tones/t1_ra1.wav',
    '撒': 'audio/tones/t1_sa1.wav',
    '沙': 'audio/tones/t1_sha1.wav',
    '师': 'audio/tones/t1_shi1.wav',
    '丝': 'audio/tones/t1_si1.wav',
    '他': 'audio/tones/t1_ta1.wav',
    '蛙': 'audio/tones/t1_wa1.wav',
    '歪': 'audio/tones/t1_wa1i.wav',
    '弯': 'audio/tones/t1_wa1n.wav',
    '汪': 'audio/tones/t1_wa1ng.wav',
    '威': 'audio/tones/t1_we1i.wav',
    '温': 'audio/tones/t1_we1n.wav',
    '窝': 'audio/tones/t1_wo1.wav',
    '乌': 'audio/tones/t1_wu1.wav',
    '西': 'audio/tones/t1_xi1.wav',
    '压': 'audio/tones/t1_ya1.wav',
    '椰': 'audio/tones/t1_ye1.wav',
    '一': 'audio/tones/t1_yi1.wav',
    '音': 'audio/tones/t1_yi1n.wav',
    '英': 'audio/tones/t1_yi1ng.wav',
    '庸': 'audio/tones/t1_yo1ng.wav',
    '迂': 'audio/tones/t1_yu1.wav',
    '晕': 'audio/tones/t1_yu1n.wav',
    '冤': 'audio/tones/t1_yua1n.wav',
    '约': 'audio/tones/t1_yue1.wav',
    '扎': 'audio/tones/t1_zha1.wav',
    '之': 'audio/tones/t1_zhi1.wav',
    '资': 'audio/tones/t1_zi1.wav',
    '癌': 'audio/tones/t2_a2i.wav',
    '岸': 'audio/tones/t2_a2n.wav',
    '昂': 'audio/tones/t2_a2ng.wav',
    '熬': 'audio/tones/t2_a2o.wav',
    '拔': 'audio/tones/t2_ba2.wav',
    '才': 'audio/tones/t2_ca2.wav',
    '茶': 'audio/tones/t2_cha2.wav',
    '池': 'audio/tones/t2_chi2.wav',
    '词': 'audio/tones/t2_ci2.wav',
    '答': 'audio/tones/t2_da2.wav',
    '额': 'audio/tones/t2_e2.wav',
    '嗯': 'audio/tones/t2_e2n.wav',
    '而': 'audio/tones/t2_e2r.wav',
    '罚': 'audio/tones/t2_fa2.wav',
    '轧': 'audio/tones/t2_ga2.wav',
    '蛤': 'audio/tones/t2_ha2.wav',
    '严': 'audio/tones/t2_ia2n.wav',
    '阳': 'audio/tones/t2_ia2ng.wav',
    '摇': 'audio/tones/t2_ia2o.wav',
    '遥': 'audio/tones/t2_ia2o.wav',
    '及': 'audio/tones/t2_ji2.wav',
    '卡': 'audio/tones/t2_ka2.wav',
    '啦': 'audio/tones/t2_la2.wav',
    '麻': 'audio/tones/t2_ma2.wav',
    '哪': 'audio/tones/t2_na2.wav',
    '藕': 'audio/tones/t2_o2u.wav',
    '爬': 'audio/tones/t2_pa2.wav',
    '其': 'audio/tones/t2_qi2.wav',
    '然': 'audio/tones/t2_ra2.wav',
    '啥': 'audio/tones/t2_sha2.wav',
    '十': 'audio/tones/t2_shi2.wav',
    '思': 'audio/tones/t2_si2.wav',
    '塔': 'audio/tones/t2_ta2.wav',
    '娃': 'audio/tones/t2_wa2.wav',
    '完': 'audio/tones/t2_wa2n.wav',
    '王': 'audio/tones/t2_wa2ng.wav',
    '为': 'audio/tones/t2_we2i.wav',
    '文': 'audio/tones/t2_we2n.wav',
    '我': 'audio/tones/t2_wo2.wav',
    '无': 'audio/tones/t2_wu2.wav',
    '习': 'audio/tones/t2_xi2.wav',
    '牙': 'audio/tones/t2_ya2.wav',
    '移': 'audio/tones/t2_yi2.wav',
    '银': 'audio/tones/t2_yi2n.wav',
    '赢': 'audio/tones/t2_yi2ng.wav',
    '涌': 'audio/tones/t2_yo2ng.wav',
    '鱼': 'audio/tones/t2_yu2.wav',
    '云': 'audio/tones/t2_yu2n.wav',
    '元': 'audio/tones/t2_yua2n.wav',
    '月': 'audio/tones/t2_yue2.wav',
    '杂': 'audio/tones/t2_za2.wav',
    '闸': 'audio/tones/t2_zha2.wav',
    '直': 'audio/tones/t2_zhi2.wav',
    '字': 'audio/tones/t2_zi2.wav',
    '矮': 'audio/tones/t3_a3i.wav',
    '俺': 'audio/tones/t3_a3n.wav',
    '盎': 'audio/tones/t3_a3ng.wav',
    '袄': 'audio/tones/t3_a3o.wav',
    '把': 'audio/tones/t3_ba3.wav',
    '草': 'audio/tones/t3_ca3.wav',
    '叉': 'audio/tones/t3_cha3.wav',
    '齿': 'audio/tones/t3_chi3.wav',
    '此': 'audio/tones/t3_ci3.wav',
    '打': 'audio/tones/t3_da3.wav',
    '恶': 'audio/tones/t3_e3.wav',
    '耳': 'audio/tones/t3_e3r.wav',
    '法': 'audio/tones/t3_fa3.wav',
    '尬': 'audio/tones/t3_ga3.wav',
    '眼': 'audio/tones/t3_ia3n.wav',
    '养': 'audio/tones/t3_ia3ng.wav',
    '咬': 'audio/tones/t3_ia3o.wav',
    '也': 'audio/tones/t3_ie3.wav',
    '己': 'audio/tones/t3_ji3.wav',
    '马': 'audio/tones/t3_ma3.wav',
    '呕': 'audio/tones/t3_o3u.wav',
    '怕': 'audio/tones/t3_pa3.wav',
    '起': 'audio/tones/t3_qi3.wav',
    '惹': 'audio/tones/t3_ra3.wav',
    '洒': 'audio/tones/t3_sa3.wav',
    '傻': 'audio/tones/t3_sha3.wav',
    '史': 'audio/tones/t3_shi3.wav',
    '死': 'audio/tones/t3_si3.wav',
    '踏': 'audio/tones/t3_ta3.wav',
    '瓦': 'audio/tones/t3_wa3.wav',
    '晚': 'audio/tones/t3_wa3n.wav',
    '往': 'audio/tones/t3_wa3ng.wav',
    '尾': 'audio/tones/t3_we3i.wav',
    '吻': 'audio/tones/t3_we3n.wav',
    '卧': 'audio/tones/t3_wo3.wav',
    '五': 'audio/tones/t3_wu3.wav',
    '洗': 'audio/tones/t3_xi3.wav',
    '哑': 'audio/tones/t3_ya3.wav',
    '已': 'audio/tones/t3_yi3.wav',
    '引': 'audio/tones/t3_yi3n.wav',
    '影': 'audio/tones/t3_yi3ng.wav',
    '永': 'audio/tones/t3_yo3ng.wav',
    '雨': 'audio/tones/t3_yu3.wav',
    '允': 'audio/tones/t3_yu3n.wav',
    '远': 'audio/tones/t3_yua3n.wav',
    '咋': 'audio/tones/t3_za3.wav',
    '眨': 'audio/tones/t3_zha3.wav',
    '指': 'audio/tones/t3_zhi3.wav',
    '子': 'audio/tones/t3_zi3.wav',
    '爱': 'audio/tones/t4_a4i.wav',
    '暗': 'audio/tones/t4_a4n.wav',
    '傲': 'audio/tones/t4_a4o.wav',
    '爸': 'audio/tones/t4_ba4.wav',
    '次': 'audio/tones/t4_ca4.wav',
    '差': 'audio/tones/t4_cha4.wav',
    '翅': 'audio/tones/t4_chi4.wav',
    '大': 'audio/tones/t4_da4.wav',
    '饿': 'audio/tones/t4_e4.wav',
    '摁': 'audio/tones/t4_e4n.wav',
    '二': 'audio/tones/t4_e4r.wav',
    '线': 'audio/tones/t4_ia4n.wav',
    '样': 'audio/tones/t4_ia4ng.wav',
    '要': 'audio/tones/t4_ia4o.wav',
    '叶': 'audio/tones/t4_ie4.wav',
    '记': 'audio/tones/t4_ji4.wav',
    '辣': 'audio/tones/t4_la4.wav',
    '骂': 'audio/tones/t4_ma4.wav',
    '殴': 'audio/tones/t4_o4u.wav',
    '气': 'audio/tones/t4_qi4.wav',
    '日': 'audio/tones/t4_ra4.wav',
    '厦': 'audio/tones/t4_sha4.wav',
    '是': 'audio/tones/t4_shi4.wav',
    '四': 'audio/tones/t4_si4.wav',
    '袜': 'audio/tones/t4_wa4.wav',
    '外': 'audio/tones/t4_wa4i.wav',
    '万': 'audio/tones/t4_wa4n.wav',
    '忘': 'audio/tones/t4_wa4ng.wav',
    '雾': 'audio/tones/t4_wu4.wav',
    '问': 'audio/tones/t4_wu4n.wav',
    '系': 'audio/tones/t4_xi4.wav',
    '亚': 'audio/tones/t4_ya4.wav',
    '意': 'audio/tones/t4_yi4.wav',
    '印': 'audio/tones/t4_yi4n.wav',
    '应': 'audio/tones/t4_yi4ng.wav',
    '用': 'audio/tones/t4_yo4ng.wav',
    '玉': 'audio/tones/t4_yu4.wav',
    '运': 'audio/tones/t4_yu4n.wav',
    '院': 'audio/tones/t4_yua4n.wav',
    '怎': 'audio/tones/t4_za4.wav',
    '炸': 'audio/tones/t4_zha4.wav',
    '志': 'audio/tones/t4_zhi4.wav',
  };

  static const _toneFallback = <int, String>{
    1: 'audio/tones/t1_ma1.wav',
    2: 'audio/tones/t2_ma2.wav',
    3: 'audio/tones/t3_ma3.wav',
    4: 'audio/tones/t4_ma4.wav',
    0: 'audio/tones/t0_ma.wav',
  };

  // ── Play one WAV file ─────────────────────────────────────────
  // Creates a fresh AudioPlayer per call — fixes sequential playback bug
  // in audioplayers v6 where completion events misfire on reused instances.
  Future<void> _playWav(String assetPath) async {
    final player = AudioPlayer();
    try {
      final completer = Completer<void>();
      player.onPlayerComplete.listen((_) {
        if (!completer.isCompleted) completer.complete();
      });
      await player.play(AssetSource(assetPath));
      await completer.future.timeout(
        const Duration(seconds: 8),
        onTimeout: () {},
      );
    } catch (e) {
      print('[TTS] playWav error: $e');
    } finally {
      await player.dispose();
    }
  }

  // ── Native Android TTS ────────────────────────────────────────
  // Used when character not in WAV map.
  // 5s timeout prevents infinite hang on broken TTS engines.
  Future<void> _native(String text, double rate) async {
    try {
      await _ch.invokeMethod<void>('speak', {
        'text': text,
        'pitch': 1.0,
        'rate': rate,
      }).timeout(const Duration(seconds: 5));
    } on TimeoutException {
      // TTS engine timed out — acceptable on broken CN ROM engines
    } on PlatformException catch (e) {
      print('[TTS] native error: ${e.message}');
    } catch (e) {
      print('[TTS] native unexpected: $e');
    }
  }

  // ── Play one character ────────────────────────────────────────
  Future<void> _playChar(String char, {double rate = 0.55}) async {
    final path = _map[char];
    if (path != null) {
      await _playWav(path);
    } else {
      await _native(char, rate);
    }
  }

  // ── Tone demo (Tones screen) ──────────────────────────────────
  Future<void> speakWithTone(String text, int toneNumber) async {
    if (isPlaying) await stop();
    isPlaying = true;
    onStart?.call();

    final path = _map[text] ?? _toneFallback[toneNumber];
    if (path != null) {
      await _playWav(path);
    } else {
      await _native(text, 0.55);
    }

    isPlaying = false;
    onDone?.call();
  }

  // ── Speak any Chinese text ────────────────────────────────────
  // Plays each CJK character sequentially.
  // Uses WAV files for known characters, native TTS for unknown.
  Future<void> speak(String text, {double rate = 0.55}) async {
    if (text.trim().isEmpty) return;
    if (isPlaying) await stop();
    isPlaying = true;
    onStart?.call();

    final chars = text.split('').where((c) {
      final code = c.codeUnitAt(0);
      return code >= 0x4E00 && code <= 0x9FFF;
    }).toList();

    if (chars.isEmpty) {
      await _native(text, rate);
    } else {
      for (int i = 0; i < chars.length; i++) {
        if (!isPlaying) break;
        await _playChar(chars[i], rate: rate);
        // Small natural pause between characters
        if (i < chars.length - 1 && isPlaying) {
          await Future.delayed(const Duration(milliseconds: 80));
        }
      }
    }

    if (isPlaying) {
      isPlaying = false;
      onDone?.call();
    }
  }

  // ── Slow speech ───────────────────────────────────────────────
  Future<void> speakSlow(String text) async {
    if (text.trim().isEmpty) return;
    if (isPlaying) await stop();
    isPlaying = true;
    onStart?.call();

    final chars = text.split('').where((c) {
      final code = c.codeUnitAt(0);
      return code >= 0x4E00 && code <= 0x9FFF;
    }).toList();

    for (int i = 0; i < chars.length; i++) {
      if (!isPlaying) break;
      await _playChar(chars[i], rate: 0.42);
      if (i < chars.length - 1 && isPlaying) {
        await Future.delayed(const Duration(milliseconds: 400));
      }
    }

    if (isPlaying) {
      isPlaying = false;
      onDone?.call();
    }
  }

  // ── Stop ─────────────────────────────────────────────────────
  Future<void> stop() async {
    isPlaying = false;
    try {
      await _ch.invokeMethod<void>('stopTts')
          .timeout(const Duration(seconds: 1));
    } catch (_) {}
    onDone?.call();
  }
}
