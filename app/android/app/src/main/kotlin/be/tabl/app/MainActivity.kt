package be.tabl.app

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import com.google.android.play.core.review.ReviewManagerFactory
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// « Partager » → Tabl, depuis TikTok, Instagram, YouTube… (2026-12-07) :
/// le texte partagé (un lien, parfois avec des mots) attend ici que Dart
/// le prenne (`PartageServiceSupabase`, canal `tabl/partages`), comme
/// l'extension de partage d'iOS.
class MainActivity : FlutterActivity() {
    private val enAttente = mutableListOf<String>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tabl/partages")
            .setMethodCallHandler { appel, resultat ->
                if (appel.method == "prendre") {
                    resultat.success(enAttente.toList())
                    enAttente.clear()
                } else {
                    resultat.notImplemented()
                }
            }
        // La fenêtre de Google Play qui propose de noter Tabl
        // (`DemandeDeNote`) : Google décide seul s'il la montre.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tabl/note")
            .setMethodCallHandler { appel, resultat ->
                if (appel.method == "demander") {
                    val note = ReviewManagerFactory.create(this)
                    note.requestReviewFlow().addOnCompleteListener { demande ->
                        if (demande.isSuccessful) {
                            note.launchReviewFlow(this, demande.result)
                        }
                    }
                    resultat.success(null)
                } else {
                    resultat.notImplemented()
                }
            }
        // Une autorisation refusée (la caméra…) : la page de Tabl dans les
        // réglages du téléphone (`ouvrirReglagesTelephone`).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tabl/reglages")
            .setMethodCallHandler { appel, resultat ->
                if (appel.method == "ouvrir") {
                    startActivity(
                        Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.fromParts("package", packageName, null),
                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                    )
                    resultat.success(null)
                } else {
                    resultat.notImplemented()
                }
            }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Rouverte après coup (rotation, mémoire) : déjà reçu.
        if (savedInstanceState == null) garder(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        garder(intent)
    }

    private fun garder(intent: Intent?) {
        if (intent?.action != Intent.ACTION_SEND || intent.type != "text/plain") return
        val texte = intent.getStringExtra(Intent.EXTRA_TEXT)?.trim()
        if (texte.isNullOrEmpty()) return
        enAttente.add(texte.take(4000))
        while (enAttente.size > 10) enAttente.removeAt(0)
    }
}
