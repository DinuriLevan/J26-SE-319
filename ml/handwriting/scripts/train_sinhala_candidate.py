"""Run from the repo in a Python 3.11 environment with handwriting requirements.
Export test fixtures first with SINHALA_REPLAY_DIR set (see report).
"""
import os
os.environ.setdefault('TF_NUM_INTRAOP_THREADS','5')
os.environ.setdefault('TF_NUM_INTEROP_THREADS','2')
os.environ.setdefault('TF_CPP_MIN_LOG_LEVEL','2')
import csv, hashlib, time, sys
from pathlib import Path
import numpy as np
import cv2
cv2.setNumThreads(1)
base=Path(__file__).resolve().parents[1]
assets=base.parents[1]/'app/assets/models/handwriting'
out=base/'results/sinhala_candidate'
out.mkdir(exist_ok=True, parents=True)
labels=(assets/'sinhala_labels.txt').read_text(encoding='utf-8-sig').splitlines()
assert len(set(labels))==len(labels)==36
seed=42
def write(name, rows):
    with (out/name).open('w',encoding='utf-8',newline='') as f:
        csv.writer(f).writerows(rows)
def read(p):
    return cv2.imdecode(np.frombuffer(p.read_bytes(),np.uint8),0)
def audit():
    root=base/'datasets/processed/sinhala'
    entries={}
    for p in sorted(root.glob('*/*.png')):
        a=read(p)
        assert a.shape==(224,224)
        h=hashlib.sha256(a.tobytes()).hexdigest()
        entries.setdefault(h,[]).append(p)
    # Group near-identical downsized foregrounds before any partitioning.
    keys=sorted(entries)
    images=[read(entries[k][0]) for k in keys]
    x=np.array([cv2.resize(255-a,(32,32),interpolation=cv2.INTER_AREA).flatten() for a in images],np.float32)
    x/=np.maximum(1,np.linalg.norm(x,axis=1,keepdims=True))
    parent=list(range(len(keys)))
    def find(j):
        while parent[j]!=j:
            parent[j]=parent[parent[j]]
            j=parent[j]
        return j
    for i,j in zip(*np.where(np.triu(x@x.T,1)>.99)):
        parent[find(i)]=find(j)
    groups={}
    for i,k in enumerate(keys):
        groups.setdefault(find(i),[]).extend(entries[k])
    valid={l:[] for l in labels}
    rejected=[['file','reason']]
    for i,paths in groups.items():
        classes={p.parent.name for p in paths}
        if len(classes)!=1 or not classes.issubset(labels):
            rejected.extend((p.name,'conflicting class') for p in paths)
            continue
        if np.sum(images[i]<128)<300:
            rejected.extend((p.name,'insufficient ink') for p in paths)
            continue
        valid[paths[0].parent.name].append((keys[i],entries[keys[i]][0]))
        rejected.extend((p.name,'duplicate') for p in paths if p!=entries[keys[i]][0])
    rng=np.random.default_rng(seed)
    rows=[['label','file','pixel_sha256','split']]
    for l,v in valid.items():
        rng.shuffle(v)
        n=len(v)
        for j,(h,p) in enumerate(v):
            part='train' if j<round(n*.7) else 'val' if j<round(n*.85) else 'test'
            rows.append((l,p.name,h,part))
    write('manifest.csv',rows)
    write('exclusions.csv',rejected)
    print('unique',len(rows)-1,'excluded',len(rejected)-1,flush=True)
def data():
    with (out/'manifest.csv').open(encoding='utf8') as f:
        rows=list(csv.reader(f))[1:]
    assert len(rows)==len({row[2] for row in rows}), 'Duplicate in manifest'
    for part in ['train','val','test']:
        pairs=[]
        for l,p,h,s in rows:
            if s!=part:
                continue
            image=read(base/'datasets/processed/sinhala'/l/p)
            assert hashlib.sha256(image.tobytes()).hexdigest()==h, p
            pairs.append((image,labels.index(l)))
        a,b=zip(*pairs)
        yield np.array(a),np.array(b)
if __name__=='__main__' and 'audit' in sys.argv:
    audit()
    sys.exit()

import tensorflow as tf
tf.keras.utils.set_random_seed(seed)
tf.config.experimental.enable_op_determinism()
L=tf.keras.layers
def build():
    x=inputs=L.Input((224,224,3),name='handwriting_image')
    x=L.Rescaling(-1/255,offset=1)(x)
    x=L.AveragePooling2D(4)(x)
    for filters in [24,48,80,112]:
        for _ in range(2):
            x=L.Conv2D(filters,3,padding='same',use_bias=False)(x)
            x=L.BatchNormalization()(x)
            x=L.ReLU()(x)
        x=L.MaxPooling2D()(x)
        x=L.SpatialDropout2D(.12)(x)
    x=L.Flatten()(x)
    x=L.Dense(160,activation='relu')(x)
    x=L.Dropout(.35)(x)
    return tf.keras.Model(inputs,L.Dense(36,activation='softmax')(x))
def augment(a,rng):
    transform=cv2.getRotationMatrix2D((112,112),rng.uniform(-9,9),rng.uniform(.88,1.1))
    transform[0]*=rng.uniform(.91,1.1)
    transform[:,2]+=rng.uniform(-8,8,2)
    a=cv2.warpAffine(a,transform,(224,224),borderValue=255)
    k=int(rng.choice([1,1,2,3]))
    if k>1:
        op=cv2.erode if rng.random()<.5 else cv2.dilate
        a=op(a,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(k,k)))
    return a
def train():
    (a,b),(v,y),_=data()
    rng=np.random.default_rng(seed)
    # Equal examples per class every epoch, augment only the training set.
    ids=[np.flatnonzero(b==j) for j in range(36)]
    assert all(len(z)>0 for z in ids)
    def stream():
        while True:
            indexes=np.concatenate([rng.choice(z,72,replace=True) for z in ids])
            rng.shuffle(indexes)
            for batch in indexes.reshape(-1,48):
                images=np.stack([augment(a[j],rng) for j in batch])
                yield np.repeat(images[...,None],3,-1),b[batch]
    model=build()
    model.compile(optimizer=tf.keras.optimizers.Adam(.001),
        loss='sparse_categorical_crossentropy',metrics=['accuracy'])
    cb=tf.keras.callbacks
    model.fit(stream(),epochs=45,steps_per_epoch=54,verbose=2,
        validation_data=(np.repeat(v[...,None],3,-1),y),
        callbacks=[cb.ModelCheckpoint(str(out/'sinhala_candidate_model.keras'),monitor='val_loss',save_best_only=True),
                   cb.CSVLogger(str(out/'history.csv')),
                   cb.ReduceLROnPlateau(patience=3,factor=.4,min_lr=1e-5),
                   cb.EarlyStopping(patience=8,restore_best_weights=True)])
    candidate=tf.keras.models.load_model(out/'sinhala_candidate_model.keras',compile=False)
    converter=tf.lite.TFLiteConverter.from_keras_model(candidate)
    (out/'sinhala_candidate_model.tflite').write_bytes(converter.convert())
    (out/'sinhala_candidate_labels.txt').write_bytes((assets/'sinhala_labels.txt').read_bytes())
if __name__=='__main__' and 'train' in sys.argv:
    train()

def evaluate():
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    from sklearn.metrics import classification_report, confusion_matrix
    hist=np.genfromtxt(out/'history.csv',delimiter=',',names=True)
    fig,axes=plt.subplots(1,2,figsize=(10,4))
    for ax,k in zip(axes,['accuracy','loss']):
        for prefix in ['','val_']:
            ax.plot(hist['epoch']+1,hist[prefix+k],label=prefix+k)
        ax.legend()
        ax.set_xlabel('Epoch')
    fig.tight_layout()
    fig.savefig(out/'history.png')
    _,_,(test,y)=data()
    sets={'test':(test,y),'mirror':(test[:,:,::-1],y)}
    folder=Path(os.environ['SINHALA_REPLAY_DIR'])
    for key in ['demo','partial','first','follow']:
        paths=sorted(folder.glob(key+'_*.rgb'))
        assert len(paths)==dict(demo=36,partial=36,first=19,follow=11)[key]
        sets[key]=(np.stack([np.fromfile(p,np.uint8).reshape(224,224,3)[:,:,0] for p in paths]),
                   np.array([labels.index(chr(int(p.stem.split('_')[1]))) for p in paths]))
    rng=np.random.default_rng(seed)
    scribbles=np.full((108,224,224),255,np.uint8)
    for a in scribbles:
        cv2.polylines(a,[rng.integers(30,194,size=(16,2),dtype=np.int32)],False,0,9)
    sets['scribble']=(scribbles,np.arange(108)%36)
    keras=tf.keras.models.load_model(out/'sinhala_candidate_model.keras',compile=False)
    keras_scores=keras.predict(np.repeat(test[...,None],3,-1),verbose=0)
    parity=[]
    summary=[['model','set','n','top1','macro_precision','macro_recall','macro_f1','same_label_at_70','other_label_at_70','FPR_wrong_target','FNR','median_ms','bytes']]
    scores=[['model','set','index','source','prediction','confidence']]
    for name,path in [('installed',assets/'sinhala_model.tflite'),('candidate',out/'sinhala_candidate_model.tflite')]:
        it=tf.lite.Interpreter(model_path=str(path),num_threads=2)
        it.allocate_tensors()
        inp,op=it.get_input_details()[0],it.get_output_details()[0]
        assert tuple(inp['shape'])==(1,224,224,3) and tuple(op['shape'])==(1,36)
        assert inp['dtype']==op['dtype']==np.float32
        for key,(images,truth) in sets.items():
            pred,conf,times=[],[],[]
            for j,a in enumerate(images):
                rgb=np.repeat(a[None,:,:,None],3,-1).astype(np.float32)
                it.set_tensor(inp['index'],rgb)
                t=time.perf_counter()
                it.invoke()
                times.append((time.perf_counter()-t)*1000)
                b=it.get_tensor(op['index'])[0]
                if name=='candidate' and key=='test':
                    parity.append((j,int(keras_scores[j].argmax()==b.argmax()),np.max(abs(keras_scores[j]-b))))
                assert abs(b.sum()-1)<.001
                pred.append(b.argmax())
                conf.append(b.max())
                scores.append([name,key,j,labels[truth[j]],labels[pred[-1]],conf[-1]])
            p,c=np.array(pred),np.array(conf)
            same=int(np.sum((p==truth)&(c>=.7)))
            other=int(np.sum((p!=truth)&(c>=.7)))
            report=classification_report(truth,p,labels=list(range(36)),target_names=labels,output_dict=True,zero_division=0)
            metrics=report['macro avg']
            valid=key in ('test','demo','first','follow')
            row=[name,key,len(p),np.mean(p==truth) if valid else '',
                 *([metrics[k] for k in ['precision','recall','f1-score']] if key=='test' else ['']*3),
                 same,other,other/(35*len(p)) if valid else '',1-same/len(p) if valid else '',np.median(times),path.stat().st_size]
            print(row)
            summary.append(row)
            if key=='test':
                cm=confusion_matrix(truth,p,labels=range(36))
                write(name+'_confusion.csv',[['actual/predicted',*labels]]+[[l,*r] for l,r in zip(labels,cm)])
                write(name+'_classification.csv',[['letter','precision','recall_or_accuracy','f1','support','accepted','false_positive_rate','false_negative_rate']]+[
                    [l,*report[l].values(),int(sum((p==i)&(truth==i)&(c>=.7))),
                     np.mean((p[truth!=i]==i)&(c[truth!=i]>=.7)),1-np.mean((p[truth==i]==i)&(c[truth==i]>=.7))]
                    for i,l in enumerate(labels)])
                fig,ax=plt.subplots(figsize=(12,11))
                ax.imshow(cm,cmap='Blues')
                ax.set_xticks(range(36))
                ax.set_yticks(range(36))
                ax.set(xlabel='Predicted label index',ylabel='Actual label index',title=name)
                for r,col in zip(*np.nonzero(cm)):
                    ax.text(col,r,str(cm[r,col]),ha='center',va='center',color='white' if cm[r,col]>cm.max()/2 else 'black')
                fig.savefig(out/(name+'_confusion.png'))
    write('comparison.csv',summary)
    write('keras_parity.csv',[['index','top1_match','max_abs_difference'],*parity])
    write('predictions.csv',scores)
if __name__=='__main__' and 'evaluate' in sys.argv:
    evaluate()
