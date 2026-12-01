<?php
// Standalone audit: real Laravel classes, simulated DB reads and HTTP only.
require 'D:/Laragon/www/taskflow-api/vendor/autoload.php';
use Illuminate\Container\Container;
use Illuminate\Support\Facades\Facade;
use Illuminate\Support\Facades\Http;
use Illuminate\Database\Connection;
use Illuminate\Database\ConnectionResolver;
use Illuminate\Database\Eloquent\Model;
use App\Models\AiPlan;
use App\Services\AI\PlannerValidator;
use App\Services\AI\GroqPlannerService;
use App\Exceptions\PlannerException;
$app = new Container;
Container::setInstance($app);
Facade::setFacadeApplication($app);
$app->instance('config', new Illuminate\Config\Repository(['ai_planner'=>['key'=>'fake-audit-key','model'=>'openai/gpt-oss-20b','timeout'=>30,'max_items'=>80,'max_context_schedules'=>200,'max_days'=>14]]));
$translator = new Illuminate\Translation\Translator(new Illuminate\Translation\ArrayLoader, 'en');
$app->instance('validator', new Illuminate\Validation\Factory($translator, $app));
$app->instance(Illuminate\Http\Client\Factory::class, new Illuminate\Http\Client\Factory);
$rows=[];
$conn=Mockery::mock(Connection::class.'[select]',[null,'audit']);
$conn->shouldReceive('select')->andReturnUsing(function () use (&$rows) {return $rows;});
$resolver=new ConnectionResolver(['audit'=>$conn]);
$resolver->setDefaultConnection('audit');
Model::setConnectionResolver($resolver);
$plan=new AiPlan(['title'=>'Audit','prompt'=>'Study every day','start_date'=>'2026-11-29','end_date'=>'2026-11-30','timezone'=>'Asia/Jakarta','preferences'=>['day_start'=>'07:00','day_end'=>'22:00','break_minutes'=>15]]);
$plan->user_id=123;
$v=new PlannerValidator;
function item($start,$end) {return ['title'=>'Study','description'=>null,'activity_type'=>'study','priority'=>'high','start_datetime'=>$start,'end_datetime'=>$end];}
function check($name,$callback) {try {$callback(); echo "PASS $name\n";} catch(Throwable $e){echo 'FAIL '.$name.' '.get_class($e).' '.$e->getMessage()."\n";}}
function expect422($callback) {try {$callback();} catch(PlannerException $e){if($e->status===422) return; throw $e;} throw new Exception('Expected rejection');}
check('valid item accepted',fn()=>$v->validate($plan,[item('2026-11-29 01:00:00','2026-11-29 02:00:00')]));
check('reversed time rejected',fn()=>expect422(fn()=>$v->validate($plan,[item('2026-11-29 02:00:00','2026-11-29 01:00:00')])));
check('outside local date range rejected',fn()=>expect422(fn()=>$v->validate($plan,[item('2026-11-28 01:00:00','2026-11-28 02:00:00')])));
check('item overlap rejected',fn()=>expect422(fn()=>$v->validate($plan,[item('2026-11-29 01:00:00','2026-11-29 02:00:00'),item('2026-11-29 01:30:00','2026-11-29 02:30:00')])));
check('insufficient break rejected',fn()=>expect422(fn()=>$v->validate($plan,[item('2026-11-29 01:00:00','2026-11-29 02:00:00'),item('2026-11-29 02:10:00','2026-11-29 03:00:00')])));
check('exact break accepted',fn()=>$v->validate($plan,[item('2026-11-29 01:00:00','2026-11-29 02:00:00'),item('2026-11-29 02:15:00','2026-11-29 03:00:00')]));
check('empty draft rejected',fn()=>expect422(fn()=>$v->validate($plan,[])));
Http::preventStrayRequests();
function fakeGroq($content,$status=200,$finish='stop') {
 Http::swap(new Illuminate\Http\Client\Factory);
 Http::preventStrayRequests();
 Http::fake(['api.groq.com/*'=>Http::response(['choices'=>[['finish_reason'=>$finish,'message'=>['content'=>$content]]]],$status)]);
}
$service=new GroqPlannerService($v);
$good=json_encode(['title'=>'Audit','feasible'=>true,'reason'=>'','items'=>[item('2026-11-29 01:00:00','2026-11-29 02:00:00')]]);
check('Groq strict schema success parsed',function()use($good,$service,$plan){fakeGroq($good);$result=$service->generate($plan);if(count($result['items'])!==1)throw new Exception('Missing items');});
foreach (['malformed JSON'=>['{',200,'stop',502],'provider rate limit'=>['',429,'stop',503],'truncated output'=>[$good,200,'length',502]] as $name=>$fixture) {
 check($name,function()use($fixture,$service,$plan){fakeGroq($fixture[0],$fixture[1],$fixture[2]);try{$service->generate($plan);}catch(PlannerException $e){if($e->status===$fixture[3])return;throw $e;}throw new Exception('Expected controlled error');});
}
$rows=[(object)['id'=>900,'start_datetime'=>'2026-11-29 03:00:00','end_datetime'=>'2026-11-29 04:00:00']];
check('active schedule overlap rejected',fn()=>expect422(fn()=>$v->validate($plan,[item('2026-11-29 03:15:00','2026-11-29 04:30:00')])));
// Item A has been repaired to 08:00 WIB; unchanged item B still overlaps a new manual event.
check('BUG reproduction: repairing A blocked by unrelated B',fn()=>expect422(fn()=>$v->validate($plan,[item('2026-11-29 01:00:00','2026-11-29 02:00:00'),item('2026-11-29 03:00:00','2026-11-29 04:00:00')])));
// A valid partial edit must still carry description: trim/null conversion occurs in Laravel middleware.
$factory=$app->make('validator');
$request=new App\Http\Requests\AI\UpdatePlanItemRequest;
$input=item('2026-11-29 01:00:00','2026-11-29 02:00:00');
check('edit body accepts nullable description',function()use($factory,$input,$request){if($factory->make($input,$request->rules())->fails())throw new Exception('Unexpected errors');});
Mockery::close();
