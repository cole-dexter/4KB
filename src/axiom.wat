;; AXIOM   /   DISK 05   /   96 seconds in 4000 bytes
;; Assemble with wat2wasm. No imports. All angles are in turns.
;;
;; a() fills two 3,145,728-sample planes of 32-bit floats at 32,768 Hz.
;; v(seconds, width, height) draws any instant in [0,96) into packed RGBA8.
;; Use positive dimensions, a 3:2 aspect and a width divisible by four.
;;
;; Linear memory (offsets in bytes)
;;       0  keyframes, wordmark and music
;;    1024  framebuffer, up to 2,076,416 pixels with the audio scratch intact
;; 8306688  silence before the first delay tap
;; 8388608  left channel
;; 20971520 right channel
;; 33554432 end
;;
;; The small floating-point constants are mostly binary fractions. This
;; leaves long runs of equal low bytes for the standalone edition's packer.
(module
 (memory (export "m") 512)

 (func $sin (param f32) (result f32)
   local.get 0 f32x4.splat call $wave f32x4.extract_lane 0)

 ;; Add one note to the dry mix. Positive keys are MIDI pitches. The key
 ;; also selects the kick (0), noise (-1) or reverse cymbal (-2). Start
 ;; at MIDI 0 in cycles per sample and multiply by 2^(1/12) per semitone.
 (func $note (param $out i32) (param $key i32) (param $dur i32) (param $amp f32) (param $fm f32)
   (local $f f32) (local $q f32) (local $p f32) (local $v f32) (local $j i32)
   f32.const 0.0002495056 local.set $f
   local.get $key i32.const 0 i32.gt_s
   if
     local.get $key local.set $j
     loop $tune
       local.get $f f32.const 1.059463094 f32.mul local.set $f
       local.get $j i32.const 1 i32.sub local.tee $j br_if $tune
     end
   end
   local.get $dur i32.const 12 i32.shl local.set $dur
   loop $sample
     f32.const 1 local.get $j f32.convert_i32_s local.get $dur f32.convert_i32_s f32.div local.tee $q f32.sub
     local.tee $v local.get $v f32.mul local.set $v
     local.get $key i32.const -2 i32.eq
     if
       local.get $q local.get $q f32.mul local.get $v f32.const 256 f32.mul f32.min local.set $v
     end
     local.get $out local.get $out f32.load
     local.get $key i32.const 0 i32.gt_s
     if (result f32)
       ;; Phase modulation decays with the note. A detuned second
       ;; oscillator stays audible after the bright attack.
       local.get $f local.get $j f32.convert_i32_s f32.mul local.tee $p
       local.get $p f32.const 2.002 f32.mul call $sin
       local.get $fm f32.mul local.get $v f32.mul f32.add call $sin
       local.get $p f32.const 1.004 f32.mul call $sin f32.const 0.5625 f32.mul f32.add
     else
       local.get $key if (result f32)
         ;; Hash the sample address so repeats are bit-identical.
         local.get $out local.get $out i32.mul i32.const 1640531527 i32.mul f32.convert_i32_s f32.const 4.656613e-10 f32.mul
       else
         local.get $q f32.const 23 f32.mul
         local.get $q f32.const 5 f32.mul local.get $q f32.const 0.03515625 f32.add f32.div f32.add call $sin
       end
     end
     local.get $amp f32.mul local.get $v f32.mul
     local.get $q f32.const 128 f32.mul f32.const 1 f32.min f32.mul
     f32.add f32.store
     local.get $out i32.const 4 i32.add local.set $out
     local.get $j i32.const 1 i32.add local.tee $j local.get $dur i32.lt_s br_if $sample
   end)

 ;; 120 BPM. One sixteenth is 4096 samples. Four bars per camera shot.
 ;; The last chord strikes at 88 seconds. Its echoes get eight seconds to decay.
 (func $audio (export "a")
    (local $n i32) (local $d i32) (local $chord i32) (local $group i32)
    (local $i i32) (local $v i32) (local $p i32) (local $q i32)
    (local $s f32)
    i32.const 8388608 local.set $d
    i32.const 8306688 i32.const 0 i32.const 25247744 memory.fill
    loop $tick
      ;; Offset within the chord table, shot index and tick within the bar.
      local.get $n i32.const 4 i32.shr_u i32.load8_u offset=560 local.set $chord
      local.get $n i32.const 6 i32.shr_u local.set $group
      local.get $n i32.const 15 i32.and local.tee $i i32.eqz
      if
        i32.const 4 local.set $v
        loop $pad
          local.get $d local.get $chord local.get $v i32.add i32.load8_u offset=512
          i32.const 30 f32.const 0.03515625 f32.const 0.0859375 call $note
          local.get $v i32.const 1 i32.sub local.tee $v br_if $pad
        end
      end
      ;; Switch the bell melody for shots 4, 5, 8 and 9 (zero-based).
      local.get $n i32.const 1 i32.and i32.eqz
      if
        local.get $n i32.const 1 i32.shr_u i32.const 63 i32.and
        local.get $group i32.const 2 i32.and i32.eqz
        local.get $group i32.const 3 i32.gt_s i32.and i32.const 6 i32.shl i32.add i32.load8_u offset=624 local.tee $v
        if
          local.get $d local.get $v i32.const 10 f32.const 0.125 f32.const 0.3125 call $note
        end
      end
      ;; Bass and arpeggios enter at 16s, drop out at 48s and return at 56s.
      local.get $group i32.const 2 i32.ge_s local.get $group i32.const 6 i32.ne i32.and
      local.get $group i32.const 11 i32.lt_s i32.and
      if
        local.get $n i32.const 1 i32.and
        if
          local.get $d local.get $chord i32.load8_u offset=512 i32.const 2 f32.const 0.140625 f32.const 0.125 call $note
        end
        local.get $d local.get $chord local.get $i i32.load8_u offset=608 i32.add i32.load8_u offset=512
        i32.const 12 i32.add i32.const 3 f32.const 0.0546875 f32.const 0.2265625 call $note
        local.get $n i32.const 63 i32.and i32.const 48 i32.eq if
          local.get $d i32.const -2 i32.const 16 f32.const 0.0546875 f32.const 0 call $note
        end
        local.get $group i32.const 2 i32.ne local.get $group i32.const 7 i32.ne i32.and
        if
          local.get $i i32.const 3 i32.and i32.eqz if
            local.get $d i32.const 0 i32.const 4 f32.const 0.34375 f32.const 0 call $note
          end
          local.get $i i32.const 7 i32.and i32.const 4 i32.eq
          local.get $n i32.const 63 i32.and i32.const 62 i32.ge_s i32.or if
            local.get $d i32.const -1 i32.const 2 f32.const 0.1796875 f32.const 0 call $note
            local.get $d i32.const 52 i32.const 1 f32.const 0.125 f32.const 0.5625 call $note
          end
          local.get $i i32.const 3 i32.and i32.const 2 i32.eq if
            local.get $d i32.const -1 i32.const 1 f32.const 0.078125 f32.const 0 call $note
          end
        end
      end
      local.get $d i32.const 16384 i32.add local.set $d
      local.get $n i32.const 1 i32.add local.tee $n i32.const 705 i32.lt_s br_if $tick
    end
    ;; Two short reflections plus a three-tick echo on the left
    ;; and a five-tick echo on the right. Read the dry sample first.
    i32.const 8388608 local.set $p
    i32.const 20971520 local.set $q
    loop $stereo
      local.get $p f32.load local.set $s
      local.get $p local.get $s
      local.get $p i32.const 49152 i32.sub f32.load f32.const 0.3125 f32.mul f32.add
      local.get $p i32.const 5772 i32.sub f32.load f32.const 0.1796875 f32.mul f32.add f32.store
      local.get $q local.get $s
      local.get $q i32.const 81920 i32.sub f32.load f32.const 0.3125 f32.mul f32.add
      local.get $q i32.const 6124 i32.sub f32.load f32.const 0.1796875 f32.mul f32.add f32.store
      local.get $p i32.const 4 i32.add local.set $p
      local.get $q i32.const 4 i32.add local.tee $q i32.const 33554432 i32.lt_s br_if $stereo
    end)

 ;; Bass key followed by four pad voices. The arp indexes the same rows.
 (data (i32.const 512)
   "\26\39\3d\40\42" ;; Dmaj9
   "\1e\38\39\3d\40" ;; F#m9
   "\28\38\3b\40\42" ;; Eadd9
   "\23\39\3b\3e\42" ;; Bm7
   "\21\39\3b\3d\40" ;; Aadd9
   "\25\38\3b\3d\40" ;; C#m7
   "\25\38\3b\3d\41" ;; C#7
   "\1e\39\3d\40\44" ;; F#m9
   "\26\39\3e\40\42" ;; Dadd9
 )
 ;; Byte offset of the harmony for each bar, including the last downbeat.
 (data (i32.const 560)
   "\00\00\05\0a\00\28\05\0a"
   "\00\14\05\0a\28\14\23\0a"
   "\05\0a\00\19\23\0a\0f\1e"
   "\00\28\14\14\0f\00\05\0a"
   "\00\14\23\0a\0f\28\05\0a"
   "\00\28\14\0a\00"
 )
 ;; Arpeggio and the two lead phrases. Zero is a rest in the lead.
 (data (i32.const 608) "\01\02\03\02\04\02\03\02\01\03\02\04\03\02\04\02")
 (data (i32.const 624)
   "\49\00\00\00\00\45\00\47\00\00\40\00\00\00\00\00"
   "\44\00\45\00\00\49\00\00\47\00\00\00\00\00\00\00"
   "\49\00\00\4c\00\00\49\00\00\45\00\00\40\00\00\00"
   "\42\00\00\00\44\00\45\00\47\00\00\00\44\00\00\00"
   "\49\00\4c\00\4e\50\00\4c\00\00\47\00\44\00\4c\00"
   "\51\00\00\4e\00\00\4c\49\00\00\44\47\49\00\00\00"
   "\49\00\4c\00\4e\00\00\53\50\00\4e\4c\00\00\47\00"
   "\4a\00\00\49\00\47\42\00\44\00\00\49\00\00\00\00"
 )

 ;; Each pair of keyframes spans eight seconds. Interpolate signed bytes
 ;; then divide channel i by 2^scale[i]. Equal endpoints make continuous
 ;; moves across a boundary. A different next row cuts on the downbeat.
 ;;
 ;;  0,1  fold angles in the XY and XZ planes
 ;;  2–4  offset after each fold
 ;;  5–7  yaw, pitch, roll
 ;;  8,9  orbit radius (or -camera Z), focal length
 ;; 10,11 camera X and Y for fly-throughs
 ;; 12    surface hue
 ;; 13    water depth, also selects the world (negative tiles XZ,
 ;;       over eight tiles XYZ and puts water beyond the far plane)
 ;; 14,15 cell radius and emissive hue
 (data (i32.const 0) "\0a\0a\06\06\06\08\09\08\02\06\05\05\07\03\06\07")
 (data (i32.const 16)
   "\00\00\3a\2d\08\f0\fb\00\1c\42\00\00\c7\0b\02\09" ;; 0s · Accretion
   "\00\00\40\2a\00\0e\fb\00\13\3c\00\00\c8\0b\40\07"
   "\00\00\40\2a\00\0e\fb\00\13\3c\00\00\c8\0b\40\07" ;; 8s · The first fold
   "\35\13\40\28\12\4a\da\06\08\2f\00\00\ce\0d\3c\fe"
   "\d7\14\46\46\1a\db\2c\09\34\3c\40\63\ce\f4\3b\fe" ;; 16s · Archipelago
   "\00\02\52\54\11\07\03\00\f4\2c\40\3d\d2\f4\40\f8"
   "\00\02\52\54\11\07\03\00\f4\2c\40\3d\d2\f4\40\f8" ;; 24s · Street level
   "\08\f5\5a\4d\1c\fe\ed\f1\94\2a\40\07\d3\f4\30\f4"
   "\29\0a\56\30\1d\06\06\00\20\33\00\40\d3\78\2b\f4" ;; 32s · Inversion
   "\08\21\53\3a\16\fc\f6\5f\c0\26\00\40\c8\78\4d\e8"
   "\19\0a\75\7b\0d\fb\01\a6\18\25\40\40\c7\78\3b\e8" ;; 40s · Inside the cell
   "\0c\06\7c\7c\00\00\00\00\d8\2b\40\40\cc\78\31\f7"
   "\be\e1\57\3d\3d\14\f9\00\14\46\00\00\84\0f\34\c8" ;; 48s · Blue hour
   "\12\e6\3f\4c\34\ef\fa\04\10\3d\00\00\89\0d\38\c1"
   "\12\e6\3f\4c\34\ef\fa\04\10\3d\00\00\df\0d\38\c4" ;; 56s · The second fold
   "\13\fd\46\48\33\ae\34\e5\09\2a\00\00\d3\0d\53\c3"
   "\12\2c\40\3d\24\0d\08\1f\20\31\40\40\d9\78\34\c3" ;; 64s · Free fall
   "\05\07\76\76\00\01\ff\bd\c0\24\40\40\d0\78\49\bd"
   "\05\07\76\76\00\01\ff\bd\20\24\40\40\d0\78\49\bd" ;; 72s · Emergence
   "\e0\33\2f\24\57\fd\0c\03\e0\2a\40\40\db\78\35\bf"
   "\48\27\4d\37\28\ed\09\f3\00\2c\40\0f\e0\f3\29\8e" ;; 80s · Home waters
   "\0c\0d\3a\2f\16\13\05\00\c0\38\40\33\ca\f3\49\8a"
   "\35\13\40\28\12\17\fb\00\0e\3e\00\00\ca\0d\40\8a" ;; 88s · Dissolution
   "\00\00\36\2b\00\04\fb\00\18\38\00\00\c6\0d\01\87"
 )
 ;; One 31-pixel row per word, least significant bit first.
 ;; The high sentinel bit rejects columns beyond the right edge.
 (data (i32.const 400)
   "\84\48\1c\c1" ;; ..#....#...#..#...###...#.....#
   "\8a\48\22\e3" ;; .#.#...#...#..#..#...#..##...##
   "\11\45\22\d5" ;; #...#...#.#...#..#...#..#.#.#.#
   "\11\42\22\c9" ;; #...#....#....#..#...#..#..#..#
   "\1f\45\22\c1" ;; #####...#.#...#..#...#..#.....#
   "\91\48\22\c1" ;; #...#..#...#..#..#...#..#.....#
   "\91\48\1c\c1" ;; #...#..#...#..#...###...#.....#
 )
 (global $base (mut i32) (i32.const 0))
 (global $q (mut f32) (f32.const 0))

 (func $param (param $i i32) (result v128)
   (local $start i32)
   global.get $base local.get $i i32.add i32.load8_s offset=32
   global.get $base local.get $i i32.add i32.load8_s offset=16 local.tee $start
   i32.sub f32.convert_i32_s global.get $q f32.mul
   local.get $start f32.convert_i32_s f32.add
   i32.const 1 local.get $i i32.load8_u i32.shl f32.convert_i32_s f32.div f32x4.splat)

 (func $tile (param v128 v128) (result v128)
   local.get 0 local.get 0 local.get 1 f32x4.mul f32x4.nearest i32.const 4 call $num f32x4.mul f32x4.sub)

 (func $sort (param v128 v128) (result v128 v128)
   local.get 0 local.get 1 f32x4.pmax
   local.get 0 local.get 1 f32x4.pmin)

 ;; Four positions, one folded space. Reflect about coordinate planes
 ;; and sort to fold 48 equivalent regions into a wedge. Rotate, double
 ;; and translate, three times. Divide the box distance by 2^3 to return
 ;; to world units. The second result lights seams in the folded space.
 (func $map (param $x v128) (param $y v128) (param $z v128) (param $ftile v128) (param $ftiley v128)
   (param $fa v128) (param $fb v128) (param $fc v128) (param $fd v128) (param $fi v128) (param $fj v128) (param $fk v128) (param $size v128) (result v128 v128)
   (local $n i32)
   local.get $x local.get $ftile call $tile local.set $x
   local.get $z local.get $ftile call $tile local.set $z
   local.get $y local.get $ftiley call $tile local.set $y
   i32.const 3 local.set $n
   loop $fold
     local.get $x f32x4.abs local.set $x
     local.get $y f32x4.abs local.set $y
     local.get $z f32x4.abs local.set $z
     local.get $x local.get $y call $sort local.set $y local.set $x
     local.get $x local.get $z call $sort local.set $z local.set $x
     local.get $y local.get $z call $sort local.set $z local.set $y
     local.get $x local.get $y local.get $fa local.get $fb call $rot
     local.set $y
     local.get $z i32.const 2 call $num f32x4.mul local.get $fc local.get $fd call $rot
     local.set $z local.set $x
     local.get $x local.get $fi f32x4.sub local.set $x
     local.get $y local.get $fj f32x4.sub local.set $y
     local.get $z local.get $fk f32x4.sub local.set $z
     local.get $n i32.const 1 i32.sub local.tee $n br_if $fold
   end
   local.get $x f32x4.abs local.get $y f32x4.abs f32x4.pmax local.get $z f32x4.abs f32x4.pmax
   local.get $size f32x4.sub f32.const 0.125 f32x4.splat f32x4.mul
   local.get $z f32x4.abs local.get $y f32x4.abs f32x4.pmin)

 (func $num (param i32) (result v128)
   local.get 0 f32.convert_i32_s f32x4.splat)

 (func $sq (param v128) (result v128)
   local.get 0 local.get 0 f32x4.mul)

 (func $unit (param v128) (result v128)
   local.get 0 i32.const 1 call $num f32x4.pmin i32.const 0 call $num f32x4.pmax)

 ;; Periodic parabolic sine approximation with a correction near the
 ;; peaks. The very same function drives the FM synth, camera and tides.
 (func $wave (param $x v128) (result v128)
   local.get $x local.get $x f32x4.nearest f32x4.sub local.tee $x
   i32.const 8 call $num i32.const 16 call $num local.get $x f32x4.abs f32x4.mul f32x4.sub f32x4.mul local.tee $x
   local.get $x f32x4.abs f32.const 0.2265625 f32x4.splat f32x4.mul f32.const 0.7734375 f32x4.splat f32x4.add f32x4.mul)

 (func $cs (param v128) (result v128)
   local.get 0 f32.const 0.25 f32x4.splat f32x4.add call $wave)

 (func $rot (param $x v128) (param $y v128) (param $a v128) (param $b v128) (result v128 v128)
   local.get $x local.get $a f32x4.mul local.get $y local.get $b f32x4.mul f32x4.sub
   local.get $y local.get $a f32x4.mul local.get $x local.get $b f32x4.mul f32x4.add)

 ;; A pair of independent cosine palettes. Square each component to
 ;; narrow the peaks and leave a little light in the shadows.
 (func $ink (param v128) (result v128)
   local.get 0 call $cs i32.const 1 call $num f32x4.add call $sq
   f32.const 0.28125 f32x4.splat f32x4.mul f32.const 0.046875 f32x4.splat f32x4.add)

 (func $colors (param $hue v128) (result v128 v128 v128)
   local.get $hue call $ink
   local.get $hue f32.const 0.3333333 f32x4.splat f32x4.sub call $ink
   local.get $hue f32.const 0.3333333 f32x4.splat f32x4.add call $ink)

 (func $mix (param v128 v128 v128 v128) (result v128)
   local.get 0 local.get 1 f32x4.mul local.get 2 local.get 3 f32x4.mul f32x4.add)

 (func $tone (param $x v128) (result v128)
   local.get $x call $unit f32x4.sqrt i32.const 255 call $num f32x4.mul i32x4.trunc_sat_f32x4_u)

 (func $video (export "v") (param $time f32) (param $w i32) (param $h i32)
   (local $ix i32) (local $iy i32) (local $adr i32) (local $line i32) (local $n i32)
   (local $u v128) (local $v v128) (local $x v128) (local $y v128) (local $z v128)
   (local $ox v128) (local $oy v128) (local $oz v128)
   (local $dx v128) (local $dy v128) (local $dz v128) (local $dd v128)
   (local $yaw v128) (local $pitch v128) (local $roll v128)
   (local $dist v128) (local $focal v128)
   (local $t v128) (local $e v128) (local $r v128)
   (local $a v128) (local $b v128) (local $c v128) (local $ao v128) (local $light v128)
   (local $fa v128) (local $fb v128) (local $fc v128) (local $fd v128) (local $fi v128) (local $fj v128) (local $fk v128) (local $ftile v128) (local $ftiley v128) (local $trap v128)
   (local $cr v128) (local $cg v128) (local $cb v128) (local $level v128) (local $water v128) (local $wave v128)
   (local $height v128) (local $fog v128) (local $stars v128) (local $glow v128) (local $sun v128)
   (local $sky v128) (local $fall v128) (local $cool v128) (local $hot v128)
   (local $size v128) (local $rr v128) (local $gg v128) (local $bb v128) (local $pulse v128) (local $mark v128) (local $fade v128) (local $steps v128) (local $live v128)
   ;; Title and exposure are symmetric at the beginning and end.
   local.get $time f32.const 48 f32.sub f32.abs f32x4.splat local.tee $a
   i32.const 42 call $num f32x4.sub call $unit call $sq i32.const 4 call $num f32x4.mul local.set $mark
   i32.const 48 call $num local.get $a f32x4.sub f32.const 0.5 f32x4.splat f32x4.mul call $unit call $sq local.set $fade
   local.get $time f32.const 0.125 f32.mul global.set $q
   global.get $q i32.trunc_f32_s i32.const 5 i32.shl global.set $base
   global.get $q global.get $q f32.floor f32.sub global.set $q
   i32.const 15 call $param call $colors local.set $bb local.set $gg local.set $rr
   i32.const 12 call $param call $colors local.set $cb local.set $cg local.set $cr
   ;; One expansion per beat. The pulse also splits the solar halo.
   local.get $time f32.const 2 f32.mul f32x4.splat call $cs call $unit call $sq local.set $pulse
   i32.const 14 call $param local.get $pulse f32.const 0.03125 f32x4.splat f32x4.mul f32x4.add local.set $size
   i32.const 0 call $param call $cs i32.const 2 call $num f32x4.mul local.set $fa
   i32.const 0 call $param call $wave i32.const 2 call $num f32x4.mul local.set $fb
   i32.const 1 call $param call $cs local.set $fc
   i32.const 1 call $param call $wave local.set $fd
   i32.const 2 call $param local.set $fi
   i32.const 3 call $param local.set $fj
   i32.const 4 call $param local.set $fk
   i32.const 5 call $param local.set $yaw
   i32.const 6 call $param local.set $pitch
   i32.const 7 call $param local.set $roll
   i32.const 8 call $param local.set $dist
   i32.const 9 call $param local.set $focal
   i32.const 0 call $num local.get $dist f32x4.neg
   local.get $pitch call $cs local.get $pitch call $wave call $rot
   local.set $oz local.set $oy
   i32.const 0 call $num local.get $oz
   local.get $yaw call $cs local.get $yaw call $wave call $rot
   local.set $oz local.set $ox

   i32.const 13 call $param local.tee $level i32.const 0 call $num f32x4.lt
   local.get $level i32.const 8 call $num f32x4.gt local.tee $ftiley v128.or v128.any_true
   if
     f32.const 0.25 f32x4.splat local.tee $ftile local.get $ftiley v128.and local.set $ftiley
     i32.const 10 call $param local.set $ox
     i32.const 11 call $param local.set $oy
     local.get $dist f32x4.neg local.set $oz
   end
   local.get $level f32x4.abs local.set $level
   i32.const 1024 local.set $adr
   loop $row
     local.get $iy i32.const 48 i32.mul local.get $h i32.div_u i32.const 34 i32.sub local.set $line
     i32.const 0 local.set $ix
     loop $pixel
       local.get $ix f32.convert_i32_s f32x4.splat v128.const f32x4 0.5 1.5 2.5 3.5 f32x4.add
       local.get $w f32.convert_i32_s f32x4.splat f32.const 0.5 f32x4.splat f32x4.mul f32x4.sub
       local.get $h f32.convert_i32_s f32x4.splat f32x4.div local.tee $u
       f32.const 0.5 f32x4.splat local.get $iy f32.convert_i32_s f32x4.splat f32.const 0.5 f32x4.splat f32x4.add
       local.get $h f32.convert_i32_s f32x4.splat f32x4.div f32x4.sub local.tee $v
       local.get $roll call $cs local.get $roll call $wave call $rot
       local.get $focal
       local.get $pitch call $cs local.get $pitch call $wave call $rot
       local.set $dz local.set $dy
       local.get $dz
       local.get $yaw call $cs local.get $yaw call $wave call $rot
       local.set $dz local.set $dx
       i32.const 1 call $num local.get $u call $sq local.get $v call $sq f32x4.add
       local.get $focal call $sq f32x4.add f32x4.sqrt f32x4.div local.set $dd
       local.get $dd local.get $dx f32x4.mul local.set $dx
       local.get $dd local.get $dy f32x4.mul local.set $dy
       local.get $dd local.get $dz f32x4.mul local.set $dz

       ;; The angles of concentric ripples increase towards the horizon.
       f32.const 0.1 f32x4.splat local.get $dy f32x4.abs f32.const 0.009765625 f32x4.splat f32x4.add f32x4.div
       local.get $time f32.const 0.01953125 f32.mul f32x4.splat f32x4.add local.tee $r
       i32.const 15 call $num f32x4.mul local.get $u f32x4.add call $wave
       local.get $r i32.const 55 call $num f32x4.mul local.get $u i32.const 16 call $num f32x4.mul f32x4.add call $wave
       f32x4.add f32.const 0.01171875 f32x4.splat f32x4.mul local.set $wave
       local.get $level local.get $wave f32x4.add local.set $height
       i32.const 0 call $num local.set $t
       i32.const 0 local.set $n
       local.get $t local.set $steps
       ;; March four rays together. Finished lanes stop advancing while
       ;; their neighbours continue, up to 56 steps or ten world units.
       ;; Folding Y about the disturbed plane traces the reflection too.
       block $end
         loop $march
           local.get $ox local.get $dx local.get $t f32x4.mul f32x4.add local.tee $x
           local.get $oy local.get $dy local.get $t f32x4.mul f32x4.add local.get $height f32x4.add local.tee $water f32x4.abs local.get $height f32x4.sub local.tee $y
           local.get $oz local.get $dz local.get $t f32x4.mul f32x4.add local.tee $z
           local.get $ftile local.get $ftiley local.get $fa local.get $fb local.get $fc local.get $fd local.get $fi local.get $fj local.get $fk local.get $size call $map local.set $trap local.tee $e
           local.get $t f32.const 0.0009765625 f32x4.splat f32x4.mul f32x4.gt
           local.get $t i32.const 10 call $num f32x4.lt v128.and local.tee $live
           v128.any_true i32.eqz br_if $end
           local.get $t local.get $e local.get $live v128.and f32x4.add local.set $t
           local.get $steps local.get $live i32x4.sub local.set $steps
           local.get $n i32.const 1 i32.add local.tee $n i32.const 56 i32.lt_s br_if $march
         end
       end
       ;; A directional derivative and fast screen-space occlusion.
       i32.const 1 call $num local.get $steps f32x4.convert_i32x4_s f32.const 0.017578125 f32x4.splat f32x4.mul f32x4.sub call $sq local.set $ao
       f32.const 0.046875 f32x4.splat local.get $trap f32.const 0.046875 f32x4.splat f32x4.add f32x4.div call $sq local.set $glow
       local.get $x f32.const 0.01171875 f32x4.splat f32x4.add
       local.get $y f32.const 0.01953125 f32x4.splat f32x4.add
       local.get $z f32.const 0.005859375 f32x4.splat f32x4.sub
       local.get $ftile local.get $ftiley local.get $fa local.get $fb local.get $fc local.get $fd local.get $fi local.get $fj local.get $fk local.get $size call $map drop local.get $e f32x4.sub i32.const 45 call $num f32x4.mul call $unit local.set $light

       ;; The sky is fixed to world space. A change in yaw sweeps the
       ;; unlit body, its corona and the star field across the horizon.
       local.get $water i32.const 0 call $num f32x4.lt
       local.get $dy i32.const 0 call $num f32x4.lt local.get $t i32.const 10 call $num f32x4.ge v128.and v128.or
       local.get $level i32.const 8 call $num f32x4.lt v128.and local.set $water
       local.get $dy local.get $dy local.get $water v128.and i32.const 2 call $num f32x4.mul f32x4.sub
       local.get $wave local.get $water v128.and f32x4.add local.set $v
       local.get $v f32.const 0.1953125 f32x4.splat f32x4.sub call $sq
       local.get $dx call $sq
       local.get $dz f32.const 0.98046875 f32x4.splat f32x4.sub call $sq f32x4.add f32x4.add f32x4.sqrt
       f32.const 0.140625 f32x4.splat f32x4.sub local.set $r
       f32.const 0.0390625 f32x4.splat local.get $r f32x4.abs f32.const 0.017578125 f32x4.splat f32x4.add f32x4.div call $sq
       f32.const 0.0029296875 f32x4.splat
       local.get $r f32.const 0.0625 f32x4.splat f32x4.sub f32x4.abs
       local.get $pulse f32.const 0.009765625 f32x4.splat f32x4.mul f32x4.sub f32x4.abs
       f32.const 0.005859375 f32x4.splat f32x4.add f32x4.div call $sq f32x4.add
       local.get $r i32.const 0 call $num f32x4.gt v128.and local.set $sun
       f32.const 0.0859375 f32x4.splat local.get $v f32x4.abs f32.const 0.15625 f32x4.splat f32x4.add f32x4.div call $sq local.set $sky
       local.get $dx i32.const 29 call $num f32x4.mul
       local.get $v i32.const 4 call $num f32x4.mul call $wave f32x4.add call $wave
       local.get $v i32.const 37 call $num f32x4.mul
       local.get $dx i32.const 5 call $num f32x4.mul call $wave f32x4.sub call $wave f32x4.mul
       local.get $dz i32.const 47 call $num f32x4.mul call $wave f32x4.mul
       call $sq call $sq call $sq call $sq call $sq
       local.get $r i32.const 0 call $num f32x4.gt v128.and local.set $stars

       local.get $t f32.const 0.1 f32x4.splat f32x4.mul call $unit call $sq local.set $fall
       i32.const 1 call $num local.get $fall f32x4.sub local.set $fog
       local.get $light call $sq local.get $ao f32x4.mul local.get $fog f32x4.mul local.set $light
       local.get $ao f32.const 0.046875 f32x4.splat f32x4.mul local.get $fog f32x4.mul
       local.get $sky local.get $stars f32x4.add local.get $fall f32x4.mul f32x4.add
       local.get $light f32x4.add local.set $cool
       local.get $glow local.get $fog f32x4.mul
       local.get $x local.get $z f32x4.add local.get $y f32x4.add
       f32.const 0.25 f32x4.splat f32x4.mul local.get $time f32.const 0.5 f32.mul f32x4.splat f32x4.sub call $wave
       i32.const 2 call $num f32x4.add local.get $pulse f32x4.add f32x4.mul
       local.get $sun local.get $stars f32x4.add local.get $fall call $sq f32x4.mul f32x4.add local.set $hot
       i32.const 1 call $num local.get $mark local.get $water v128.and f32.const 0.21875 f32x4.splat f32x4.mul f32x4.sub
       local.get $fade f32x4.mul local.tee $a
       local.get $hot f32x4.mul local.set $hot
       local.get $cool local.get $a f32x4.mul local.set $cool
       ;; SIMD shifts take a single count. Build four different bit
       ;; masks via the float exponent instead. Saturation maps excess
       ;; columns to all ones, making the AND with a row negative.
       local.get $line i32.const 7 i32.lt_u
       if
         local.get $u i32.const 48 call $num f32x4.mul f32.const 142.5 f32x4.splat f32x4.add
         i32x4.trunc_sat_f32x4_s i32.const 23 i32x4.shl i32x4.trunc_sat_f32x4_u
         local.get $line i32.const 4 i32.mul v128.load32_splat offset=400 v128.and
         i32.const 0 call $num i32x4.gt_s local.get $mark v128.and local.tee $a
         local.get $hot f32x4.add local.set $hot
         local.get $a local.get $cool f32x4.add local.set $cool
       end
       local.get $hot local.get $rr local.get $cool local.get $cr call $mix local.set $a
       local.get $hot local.get $gg local.get $cool local.get $cg call $mix local.set $b
       local.get $hot local.get $bb local.get $cool local.get $cb call $mix local.set $c
       local.get $adr i32.const -16777216 i32x4.splat
       i32.const 1 call $num
       local.get $water f32.const 0.5 f32x4.splat v128.and f32x4.sub
       local.get $focal local.get $dd f32x4.mul call $sq f32x4.mul local.set $dd
       local.get $c local.get $dd f32x4.mul call $tone i32.const 16 i32x4.shl v128.or
       local.get $b local.get $dd f32x4.mul call $tone i32.const 8 i32x4.shl v128.or
       local.get $a local.get $dd f32x4.mul call $tone v128.or v128.store
       local.get $adr i32.const 16 i32.add local.set $adr
       local.get $ix i32.const 4 i32.add local.tee $ix local.get $w i32.lt_s br_if $pixel
     end
     local.get $iy i32.const 1 i32.add local.tee $iy local.get $h i32.lt_s br_if $row
   end)
)
